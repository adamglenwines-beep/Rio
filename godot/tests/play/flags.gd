extends "res://tests/play/play_test.gd"
## Every start flag that is read once the scene stands: old switches, checks, pictures. It was the second half of _ready() in
## scripts/main.gd. Each check says beside its flag what it is for.


func run() -> void:
	var p1_args := Array(OS.get_cmdline_user_args()).filter(func(a): return a != "--play")
	var his_way := FreshStart.his_way(p1_args)                # C1 (v1.354): --freshstart plays the way Adam does: nothing is switched, so plots are drawn and none come by themselves, as in a game he opens
	var draw_test := p1_args.any(func(a): return str(a).get_slice("=", 0) == "--drawtest")   # C1: that starts the stories (tests/qa/stories.gd), which play that way too
	if OS.get_cmdline_user_args().has("--timing"):
		print("Start-up: ", Time.get_ticks_msec(), " ms from the engine starting to the scene being built")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--services=") and game.field:        # stand-in services for the households print: kind:x:z,kind:x:z
			for part in arg.trim_prefix("--services=").split(","):
				var b := part.split(":")
				var at := Vector2(float(b[1]), float(b[2]))
				var sv := {"kind": b[0], "at": at, "y": PlotField.height(at.x, at.y) if PlotField.hill else 0.0}
				if b.size() > 3 and b[3].begins_with("pad") and PlotField.hill:   # a levelled piazza, as placing a well on a slope gives (for pictures); pad-2 = 2 m lower
					var hs := game.field.level_heights(at)
					sv["pad_y"] = Levelling.clamp_y(hs, Levelling.default_y(hs) + float(b[3].trim_prefix("pad")) if b[3].length() > 3 else Levelling.default_y(hs))
				game.field.services.append(sv)
			game.field.services_changed()
			if Households.on or Towns.on:
				game.field.refresh(false)
		if arg.begins_with("--placeat=") and game.field:         # place something through the game's own rules (for pictures): kind:x:z
			var pb := arg.trim_prefix("--placeat=").split(":")
			print("Place at: %s -> %s" % [arg, game.field.place_service(pb[0], Vector2(float(pb[1]), float(pb[2])))])
			game.field.refresh()
		if arg == "--svcclick" and game.field:                     # check: a click on the top of each drawn building finds that building
			await game.get_tree().process_frame
			await game.get_tree().process_frame
			var cam3 := game.get_viewport().get_camera_3d()
			var ok := 0
			var all := 0
			for root in game.field.services_node.get_children():
				if not root.has_meta("svc_at"):
					continue
				var box: AABB = game.field._drawn_box(root)
				if box.size == Vector3.ZERO:
					continue
				var top := box.get_center() + Vector3(0, box.size.y * 0.45, 0)
				if cam3.is_position_behind(top):
					continue
				var sp := cam3.unproject_position(top)
				if sp.x < 0 or sp.y < 0 or sp.x > game.get_viewport().get_visible_rect().size.x or sp.y > game.get_viewport().get_visible_rect().size.y:
					continue
				all += 1
				var got = game.field.service_under(sp)
				var want: Vector2 = root.get_meta("svc_at")
				var good: bool = got != null and (got.at as Vector2).is_equal_approx(want)
				if good:
					ok += 1
				print("Service click: %s at %s -> %s" % [root.name, want, "found" if good else ("found " + str(got.kind) if got != null else "nothing")])
			print("Service click: %d of %d buildings in view found by a click on their top" % [ok, all])
		if arg.begins_with("--reach=") and game.field:           # the reach view: all / water / food / fuel / faith
			game.field.reach_view = arg.trim_prefix("--reach=")
			game.field.services_changed()
		if arg.begins_with("--turns=") and game.field:           # work the town out again this many times (households take a turn each)
			for i in int(arg.trim_prefix("--turns=")):
				game.field.refresh(false)
		if arg.begins_with("--pick=") and game.field:            # open the function picker on the house nearest x,z (for pictures, v1.57)
			var pk := arg.trim_prefix("--pick=").split(",")
			var psv = null
			for sv in game.field.services:                            # a placed thing right there: its pop-up instead (A2)
				if (sv.at as Vector2).distance_to(Vector2(float(pk[0]), float(pk[1]))) < 2.0:
					psv = sv
			if psv != null:
				game.field.set_tool("use")
				game.field._fill_service_popup(psv)
				continue
			var ph = Uses.house_near(game.field.plots.houses, Vector2(float(pk[0]), float(pk[1])))
			if ph == null:
				for h in game.field.plots.houses:
					if h.kind != "annex" and (ph == null or (h.m as Vector2).distance_to(Vector2(float(pk[0]), float(pk[1]))) < (ph.m as Vector2).distance_to(Vector2(float(pk[0]), float(pk[1])))):
						ph = h
			if ph != null:
				game.field.set_tool("use")
				game.field.picked = ph.m
				game.field._fill_picker()
				game.field._draw_preview()
				game.field._status()
		if arg == "--placetest" and game.field:                  # the place tool, tried by script (v1.53)
			of("whole_game")._place_test()
		if arg.begins_with("--playtest") and game.field:         # the game, played by script (v1.58)
			of("whole_game")._play_test(arg.trim_prefix("--playtest").trim_prefix("="))
	for arg in OS.get_cmdline_user_args():
		if arg == "--switchtest" and game._sw_count > 0 and not game._sw_rebuilt.has(game._sw_last):   # a switch rebuilt the scene
			game._sw_rebuilt.append(game._sw_last)
		if arg == "--freshstart" and game.field and not draw_test and game._save_test_before == "" and game._pe_before == "" and game._wl_before == "" and game._ct_before == "" and not Engine.has_meta("co_before") and game._level_before == "" and game._fixed_before.is_empty() and game._sw_count == 0 and not Engine.has_meta("p1_before") and not Engine.has_meta("l4_before") and not Engine.has_meta("u1_before") and not Engine.has_meta("l2_before") and not Engine.has_meta("l3_x") and not Engine.has_meta("w1_before") and not Engine.has_meta("l5_x") and not Engine.has_meta("u2_x") and not Engine.has_meta("l6_pass") and not Engine.has_meta("pd_before"):                 # K1: the fresh-start game, no top-ups (data/fresh_start.json)
			var fs := FreshStart.new()
			fs.quiet = OS.get_cmdline_user_args().has("--freshquiet")
			fs.drawn = his_way                                   # C1 (v1.354): the plots are drawn with the Plots tool, with real clicks
			fs.main = game
			var fdays := -1
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("--freshdays="):
					fdays = int(a2.trim_prefix("--freshdays="))
			await fs.run(game.field, fdays)
			if fs.broken() != "":                                  # C1: the Plots tool did not do what it must: nothing after this can be trusted
				game.get_tree().quit(1)
				return
			if not FreshStart.goes_on(OS.get_cmdline_user_args()):
				game.get_tree().quit()
		if arg.begins_with("--loadtest=") and game.field:        # v1.141: load a slot in a newly opened game, print the town, quit
			if game._save_test_before == "":
				game._save_test_before = "loading"
				game.field.load_game(arg.trim_prefix("--loadtest="))
			else:
				await game.get_tree().process_frame
				print("Load test: " + of("saves_and_speed")._save_sum())
				print("Load test: %d islands in the sea; not yet charted: %s" % [Island.isles.size(), str(game.field.uncharted())])   # N2
				for ltid in Towns.ids():                            # M1: the stables of a loaded game, and its mules
					print("Load test: %s: stables %s; mules %d" % [str(Towns.book(int(ltid)).name), str(game.field.services.filter(func(x): return Carrying.is_stable(str(x.kind)) and int(x.get("town", 0)) == int(ltid)).map(func(x): return str(x.kind))), game.field.town_mules(int(ltid))])
				var unstored := 0                                   # R1: every approved plot of a loaded game is stored
				for hq in game.field._planned:
					if hq.kind != "annex" and Play.is_approved(hq) and not hq.has("pid"):
						unstored += 1
				print("Load test: %d stored plots, %d approved plots not stored, %d built houses with no stored plot" % [Play.fixed.size(), unstored, Play.homes.keys().filter(func(id): return not Play.fixed.has(id)).size()])
				if not "--shots" in " ".join(OS.get_cmdline_user_args()):   # v1.308: with --shots it stays to take the pictures
					game.get_tree().quit()
		if arg == "--websave" and game.field:                    # v1.141: browser check, first page load: save the new game to slot "webtest"
			print("Web save: " + ("saved" if SaveGame.save(game.field, "webtest") else "FAIL " + SaveGame.last_note))
		if arg == "--webload" and game.field:                    # v1.141: browser check, after the page is reloaded: is the save still there?
			print("Web save: after reload: " + ("PASS found " + SaveGame.describe("webtest") if SaveGame.describe("webtest") != "" else "FAIL not found"))
		if draw_test and arg.get_slice("=", 0) == "--drawtest" and game.field:   # C1 (v1.354): the old draw test did not know today's way of drawing and is gone; --drawtest starts the stories, --drawtest=<folder> with a picture of each
			if not Engine.has_meta("qa_loaded"):
				print("Draw test: the old test is gone; these are the stories instead, played with the real mouse and keys (tests/qa/stories.gd). One command for all of them: tools/run/stories.sh")
			arg = "--qa=res://tests/qa/stories.gd"
		if arg.begins_with("--qa=") and game.field:              # v1.313: a check or picture script kept in its own file (tests/qa/): run(main). --qasave=<slot> loads a save first
			if not Engine.has_meta("qa_loaded"):
				Engine.set_meta("qa_loaded", true)
				for a2 in OS.get_cmdline_user_args():
					if a2.begins_with("--qasave="):
						Engine.set_meta("pd_before", true)
						game.field.load_game(a2.trim_prefix("--qasave="))
						return
			var qa = load(arg.trim_prefix("--qa=")).new()
			game._qa_now = qa                                          # (kept while it waits for frames)
			qa.run(game)
		if arg == "--hidesea":                             # issue 1, for pictures: every mesh drawn with the water shader hidden
			var todo: Array = [game.get_tree().root]
			var hid := 0
			while not todo.is_empty():
				var nd: Node = todo.pop_back()
				todo.append_array(nd.get_children())
				if nd is GeometryInstance3D:
					var gm: Material = (nd as GeometryInstance3D).material_override
					if gm == null and nd is MeshInstance3D and (nd as MeshInstance3D).mesh and (nd as MeshInstance3D).mesh.get_surface_count() > 0:
						gm = (nd as MeshInstance3D).mesh.surface_get_material(0)
					if gm is ShaderMaterial and (gm as ShaderMaterial).shader and str((gm as ShaderMaterial).shader.resource_path).contains("water"):
						(nd as Node3D).visible = false
						hid += 1
			print("Hide sea: %d meshes hidden" % hid)
		if arg.begins_with("--ghost=") and game.field:           # issue 14, for pictures: the Build tool's ghost for kind:x:z:turn
			var gp := arg.trim_prefix("--ghost=").split(":")
			game.field.place_kind = gp[0]
			game.field.set_tool("place")
			game.field.place_turn = int(gp[3]) if gp.size() > 3 else 0
			game.field._hover = Vector2(float(gp[1]), float(gp[2])) if gp[1] != "lane" else Vector2.ZERO
			game.field._hover_ok = true
			if gp[1] == "lane":                                  # the first spot beside the first lane where it can go
				var ln: Array = Array(game.field.plots.lines[0].pts)
				Towns.book(0).purse = int(Towns.book(0).purse) + 500
				for i in range(2, ln.size() * 2 - 4):
					var li := 2 + i / 2
					if li >= ln.size() - 1:
						break
					var dq: Vector2 = ((ln[li + 1] as Vector2) - (ln[li - 1] as Vector2)).normalized()
					var hv: Vector2 = (ln[li] as Vector2) + Vector2(-dq.y, dq.x) * 5.0 * (1.0 if i % 2 == 0 else -1.0)
					if game.field.place_service(gp[0], game.field.place_spot(gp[0], hv), false, true) == "":
						game.field._hover = hv
						break
			game.field._update_ghost()
			game.field._draw_preview()
			print("Ghost: %s at %s: %s (preview surfaces %d)" % [gp[0], game.field._ghost.get("at"), game.field._ghost.get("why"), game.field.preview_mi.mesh.get_surface_count() if game.field.preview_mi.mesh else -1])
			for fr in 30:
				await game.get_tree().process_frame
			var gat: Vector2 = game.field._ghost.get("at", Vector2.ZERO)
			var c3 := game.get_viewport().get_camera_3d()
			print("Ghost later: %s at %s: %s, tool %s, on screen at %s, preview aabb %s visible %s" % [game.field._ghost.get("kind"), gat, game.field._ghost.get("why"), game.field.tool, c3.unproject_position(Vector3(gat.x, game.field.height(gat.x, gat.y), gat.y)) if c3 else "?", game.field.preview_mi.get_aabb(), game.field.preview_mi.is_visible_in_tree()])
		if arg.begins_with("--dayphase=") and game.field:       # for pictures: the time of the game's day, 0 dawn to 1 next dawn
			Coin.clock = float(arg.trim_prefix("--dayphase=")) * float(Coin.cfg.rent.every_seconds)
		if arg == "--smokecheck" and game.field:                 # the lime kilns smoke only on days they burned: check it against the rules, then with lime off
			await game.get_tree().process_frame
			var ok := true
			var lines := []
			for pass_ in ["as played", "kilns idle", "lime off"]:
				if pass_ == "kilns idle":
					for t in Towns.books:
						Towns.book(int(t))["kiln_last"] = {"made": 0, "idle": 9, "why": "test"}
					game.field.kiln_smoke_update()
				if pass_ == "lime off":
					Lime.on = false
					game.field.services_changed()
					await game.get_tree().process_frame
				for rt in game.field.services_node.get_children():
					if str(rt.get_meta("svc_kind", "")) != "lime_kiln" or rt.is_queued_for_deletion():
						continue
					var t := game.field.owner_town(rt.get_meta("svc_at"))
					var kl: Dictionary = Towns.book(t).get("kiln_last", {}) if t >= 0 else {}
					var ks = rt.get_node_or_null("Smoke")
					var want: bool = Lime.on and int(kl.get("made", 0)) > 0
					var got: bool = ks != null and ks.working and ks.puffs.emitting and ks.embers.visible
					ok = ok and (want == got or (want and int(kl.get("idle", 0)) > 0))
					lines.append("%s: town %d made %d idle %d -> smoke %s" % [pass_, t, int(kl.get("made", 0)), int(kl.get("idle", 0)), "on" if got else "off"])
			for l in lines:
				print("Smoke check: " + l)
			print("Smoke check: %s" % ("PASS" if ok and not lines.is_empty() else "FAIL"))
			game.get_tree().quit()
		if arg == "--propcheck" and game.field:                  # overnight 7: which props each building of these kinds carries
			await game.get_tree().process_frame
			for root in game.field.services_node.get_children():
				var kd := str(root.get_meta("svc_kind", ""))
				if kd in ["bread_stall", "oil_stall", "olive_press", "osteria", "lime_kiln", "salting_house", "market_stall"]:
					var names := []
					var todo: Array = root.get_children()
					while not todo.is_empty():
						var nd: Node = todo.pop_front()
						if nd.has_meta("prop"):
							names.append(str(nd.get_meta("prop")))
						elif nd is Node3D and nd.get_child_count() > 0 and nd.scene_file_path != "":
							names.append(nd.scene_file_path.get_file().get_basename())
						else:
							todo.append_array(nd.get_children())
					print("Prop check: %s: %s" % [kd, ", ".join(names)])
			game.get_tree().quit()
		if arg.begins_with("--placelater=") and game.field:      # for pictures: like --placeat (kind:x:z,...), after the scripted game; the town is given the price
			for one in arg.trim_prefix("--placelater=").split(","):
				var pb2 := one.split(":")
				Towns.book(Towns.active).purse = int(Towns.book(Towns.active).purse) + 500
				var spot := Vector2(float(pb2[1]), float(pb2[2]))
				if game.field.place_service(pb2[0], spot, false, true) != "":      # look round the well for a free spot on the piazza
					var w0: Vector2 = Towns.book(Towns.active).at
					for rr in [4.0, 5.5, 7.0, 3.0, 8.5]:
						var found := false
						for k in 16:
							var q: Vector2 = w0 + Vector2.from_angle(TAU * k / 16.0) * rr
							if game.field.place_service(pb2[0], q, false, true) == "":
								spot = q
								found = true
								break
						if found:
							break
				print("Place later: %s -> '%s'" % [one, game.field.place_service(pb2[0], spot)])
			game.field.refresh()
		if arg.begins_with("--camat=") and game.field:           # for pictures: one close view of the first of each kind named (kind,kind,...)
			var dd := 9.0
			var cyaw := 205.0
			for a3 in OS.get_cmdline_user_args():
				if a3.begins_with("--camdist="):
					dd = float(a3.trim_prefix("--camdist="))
				if a3.begins_with("--camyaw="):
					cyaw = float(a3.trim_prefix("--camyaw="))
			game.views = []
			for kd in arg.trim_prefix("--camat=").split(","):
				for sv in game.field.services:
					if str(sv.kind) == kd:
						var vy := cyaw
						if OS.get_cmdline_user_args().has("--camfront"):   # for pictures: yaw counted from the building's own front, however it was turned
							for rt in game.field.services_node.get_children():
								if rt.get_meta("svc_at", Vector2.INF) == sv.at and not rt.is_queued_for_deletion():
									vy = cyaw + rad_to_deg((rt as Node3D).rotation.y)
						game.views.append({"name": kd, "target": Vector3((sv.at as Vector2).x, float(sv.get("y", 0.0)) + 0.8, (sv.at as Vector2).y), "yaw": vy, "pitch": -26.0, "dist": dd, "fov": 50.0})
						break
			print("Cam at: %d views: %s" % [game.views.size(), ", ".join(game.views.map(func(v): return str(v.name)))])
		if arg == "--layersclick" and game.field and game.field.game_ui:   # overnight 5: the Map layers button and its boxes, through the clicks
			var g = game.field.game_ui
			var res := []
			var okl := true
			(g.map_btn as Button).pressed.emit()
			await game.get_tree().process_frame
			okl = okl and g.map_panel.visible
			res.append("panel %s" % ("open" if g.map_panel.visible else "SHUT"))
			var box = func(k: String) -> CheckBox: return g.map_panel.find_child("Layer_" + k, true, false)
			box.call("springs").button_pressed = false
			box.call("resources").button_pressed = false
			box.call("reach").button_pressed = true
			box.call("courses").button_pressed = true
			for fr in 30:
				await game.get_tree().process_frame
			var marks = game.get_node_or_null("IslandMarks")
			var res_lbl := 0
			if marks:
				for c in marks.get_children():
					if c is Label3D and (c as Label3D).visible and str(c.get_meta("layer", "")) == "resources":
						res_lbl += 1
			res.append("springs drawn %s, resource signs shown %d, reach view %s, courses %s" % [game.field.springs_mi.visible, res_lbl, game.field.reach_view, game.field.show_courses])
			okl = okl and not game.field.springs_mi.visible and res_lbl == 0 and game.field.reach_view == "all" and game.field.show_courses
			box.call("springs").button_pressed = true
			box.call("resources").button_pressed = true
			box.call("reach").button_pressed = false
			box.call("courses").button_pressed = false
			game.cam.set_view({"target": Vector3(40, 0, -20), "yaw": 20.0, "pitch": -60.0, "dist": 320.0, "fov": 45.0})   # zoomed right out
			for fr in 40:
				await game.get_tree().process_frame
			var shown := 0
			var hover := ""
			for sp in game.map_icons:
				if is_instance_valid(sp) and (sp as Sprite3D).visible and (sp as Sprite3D).modulate.a > 0.5:
					shown += 1
					if hover == "" and not game.cam.is_position_behind((sp as Sprite3D).global_position):
						var spos := game.cam.unproject_position((sp as Sprite3D).global_position)
						Input.warp_mouse(spos)
						hover = game.map_icon_under(spos)
			res.append("zoomed out: %d icons shown, hover reads '%s'; reach back %s" % [shown, hover, game.field.reach_view])
			okl = okl and shown > 0 and hover != "" and game.field.reach_view == "off"
			print("Layers click: %s: %s" % ["PASS" if okl else "FAIL", " | ".join(res)])
			if not "--shots" in " ".join(OS.get_cmdline_user_args()):
				game.get_tree().quit()
		if arg == "--foundclick" and game.field:                # overnight 4: founding a town, found through the clicks
			var b0 := Towns.book(0)
			Boatyard.owned(b0, "tartana")
			b0.boats["tartana"] = int(b0.boats.get("tartana", 0)) + 1
			b0.purse = int(b0.purse) + 500
			game.field.set_tool("select")
			var res := []
			var okf := true
			var dock = game.field._dock_of(0)
			var tip: Vector2 = (dock.at as Vector2) + (dock.dir as Vector2).normalized() * PlotField.dock_length() * 0.6
			await _click_world(Vector3(tip.x, 0.6, tip.y))           # 1. click the dock
			var tab = game.field.picker_box.find_child("DockTab_found", true, false)
			okf = okf and tab != null
			res.append("dock pop-up %s" % ("opened" if tab != null else "NOT opened"))
			if tab:
				(tab as Button).pressed.emit()                           # 2. its New town page: the how-to line, then Load
				await game.get_tree().process_frame
				var how = game.field.picker_box.find_child("HowToFound", true, false)
				res.append("how-to line %s" % ("shown" if how != null else "MISSING"))
				okf = okf and how != null
				var kb = game.field.picker_box.find_child("BoatKind", true, false)
				for k in 3:                                           # the tartana, as Adam
					if kb == null or str(game.field.boat_plan_now().boat) == "tartana":
						break
					(kb as Button).pressed.emit()
					await game.get_tree().process_frame
					kb = game.field.picker_box.find_child("BoatKind", true, false)
				var lb = game.field.picker_box.find_child("BoatLoad", true, false)
				if lb:
					(lb as Button).pressed.emit()
				await game.get_tree().process_frame
				res.append("loaded %s" % str(game.field.boat_load.get("boat", "nothing")))
				okf = okf and not game.field.boat_load.is_empty()
			for fr in 40:
				await game.get_tree().process_frame
			var hints: int = game.field._found_hints.get_child_count() if game.field._found_hints else 0
			var want_hints := 0
			for sp0 in Island.springs():
				if Island.which(sp0.x, sp0.y) > 0 and game.field.charted_at(sp0) and game.field.services.all(func(o): return (o.at as Vector2).distance_to(sp0) > 1.0):
					want_hints += 1
			res.append("%d \"found a town here\" signs (%d free springs on charted islands)" % [hints, want_hints])
			okf = okf and hints == want_hints
			game.field.close_picker()
			var moored = null
			for c in game.field.moored_node.get_children() if game.field.moored_node else []:
				if not c.is_queued_for_deletion() and bool(c.get_meta("moored", {}).get("loaded", false)):
					moored = c
			if moored != null:                                    # 3. click the loaded boat: the dock's New town page
				await _click_world((moored as Node3D).global_position + Vector3(0, 1.5, 0))
				var txt := _all_label_text(game.field.picker_box)
				res.append("boat click: %s" % ("New town page" if txt.contains("Loaded:") else "WRONG PAGE"))
				okf = okf and txt.contains("Loaded:")
			else:
				okf = false
				res.append("no loaded boat moored")
			var target := Vector2.INF                                # 4. the well tool over a hinted spring: ghost and cost
			for sp in Island.springs():
				var ii := Island.which(sp.x, sp.y)
				if ii > 0 and game.field.charted_at(sp) and game.field.services.all(func(o): return (o.at as Vector2).distance_to(sp) > 1.0):
					target = sp
					break
			if target != Vector2.INF:
				game.field.place_kind = "fountain"
				game.field.set_tool("place")
				game.cam.set_view({"target": Vector3(target.x, game.field.height(target.x, target.y), target.y), "yaw": 30.0, "pitch": -60.0, "dist": 40.0, "fov": 50.0})
				for fr in 5:
					await game.get_tree().process_frame
				var mv := InputEventMouseMotion.new()
				mv.position = game.get_viewport().get_camera_3d().unproject_position(Vector3(target.x, game.field.height(target.x, target.y), target.y))
				game.field._unhandled_input(mv)
				res.append("well ghost over the spring: '%s'" % game.field.note)
				okf = okf and str(game.field.note).contains("free")
			var un := ""                                              # 5. an uncharted island, clicked
			for i in range(1, Island.isles.size()):
				if not Chart.known(str(Island.isles[i].name)):
					un = str(Island.isles[i].name)
					var ua: Vector2 = Island.isles[i].at
					game.field.set_tool("select")
					await _click_world(Vector3(ua.x, game.field.height(ua.x, ua.y), ua.y))
					res.append("click on uncharted %s: '%s'" % [un, game.field.note])
					okf = okf and str(game.field.note).begins_with("Not charted")
					break
			if un == "":
				res.append("(every island is charted by now: the uncharted click was not tried)")
			print("Found click: %s: %s" % ["PASS" if okf else "FAIL", " | ".join(res)])
			game.get_tree().quit()
		if arg == "--mooredcheck" and game.field:               # overnight 3: idle owned boats moored; a tartana loaded for founding shows at the dock with cargo
			var b0 := Towns.book(0)
			Boatyard.owned(b0, "tartana")
			b0.boats["tartana"] = int(b0.boats.get("tartana", 0)) + 1   # Adam's case: a tartana built at the yard
			b0.purse = int(b0.purse) + 500
			var dock = game.field._dock_of(0)
			game.field.boat_plan = {"boat": "tartana", "cargo": {"stone": 6, "wood": 4}, "settlers": 1}
			var lw: String = game.field.load_boat(dock) if dock != null else "no dock"
			for fr in 60:
				await game.get_tree().process_frame
			var n := 0
			var loaded_ok := false
			var kinds := {}
			if game.field.moored_node:
				for c in game.field.moored_node.get_children():
					if c.is_queued_for_deletion():
						continue
					n += 1
					var e: Dictionary = c.get_meta("moored", {})
					kinds[str(e.get("kind", "?"))] = int(kinds.get(str(e.get("kind", "?")), 0)) + 1
					if bool(e.get("loaded", false)) and c.get_node_or_null("Cargo") != null:
						loaded_ok = true
			var okm := n > 0 and loaded_ok and lw == ""
			print("Moored check: %s: %d boats moored %s; the loaded tartana with cargo on deck: %s (load: '%s')" % ["PASS" if okm else "FAIL", n, str(kinds), loaded_ok, lw])
			if not "--shots" in " ".join(OS.get_cmdline_user_args()):
				game.get_tree().quit()
		if arg == "--wellclick" and game.field:                  # overnight 2: click the town's well; its pop-up counts houses
			game.field.set_tool("select")
			var w: Vector2 = Towns.book(0).at
			await _click_world(Vector3(w.x, game.field.height(w.x, w.y) + 1.0, w.y))
			var txt := _all_label_text(game.field.picker_box) if game.field.picker_box else ""
			if txt == "":
				print("Well click: picker shown %s, note '%s', hover %s ok %s, well at %s" % [game.field.picker.visible if game.field.picker else false, game.field.note, game.field._hover, game.field._hover_ok, w])
			var cnt: Dictionary = game.field.town_counts(0)              # issue 17: the town card's tiles match the town's counts
			var okw := txt.contains("Town level") and game.field.picker_box.find_child("WellCard", true, false) != null
			for k in ["l2", "l3", "l4", "l5", "families"]:
				var tile: Node = game.field.picker_box.find_child("Count_" + k, true, false)
				okw = okw and tile != null and int(tile.get_meta("have", -1)) == int(cnt.get(k, 0))
			okw = okw and game.field.game_ui.check(game.field.picker) == 0
			for wa in OS.get_cmdline_user_args():
				if wa.begins_with("--wellshot="):
					await game.get_tree().process_frame
					game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--wellshot="))
			var t1 := game.field.picker_box.find_child("Tab1", true, false) as Button   # the second tab, by a click
			if t1 != null:
				await _click_control(t1)
				await game.get_tree().process_frame
				var pp := game.field.picker_box.find_child("PiazzaPart", true, false) as Control
				okw = okw and game.field.well_tab == 1 and pp != null and pp.is_visible_in_tree() and game.field.game_ui.check(game.field.picker) == 0
				for wa in OS.get_cmdline_user_args():
					if wa.begins_with("--wellshot="):
						game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--wellshot=").replace(".png", "_tab2.png"))
				var t0 := game.field.picker_box.find_child("Tab0", true, false) as Button
				if t0 != null:
					await _click_control(t0)
			print("Well click: %s: %s" % ["PASS" if okw else "FAIL", (txt.substr(txt.find("Town level"), 300) if txt.find("Town level") >= 0 else txt.left(300)).replace("\n", " | ")])
			game.get_tree().quit()
		if arg == "--storeclick" and game.field:                 # issue 15: a store house's line per stall, through the clicks
			var b0 := Towns.book(0)
			b0.purse = int(b0.purse) + 2000
			b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 200
			b0.stock["wood"] = int(b0.stock.get("wood", 0)) + 200
			var w0: Vector2 = b0.at
			var put := Vector2.INF
			for r in [30.0, 40.0, 50.0, 60.0, 75.0, 90.0]:
				for k in 12:
					var at: Vector2 = w0 + Vector2.from_angle(TAU * k / 12.0) * r
					if game.field.place_service("store_house", at) == "":
						put = at
						break
				if put != Vector2.INF:
					break
			var msg := "no store house could be placed"
			var oks := false
			if put != Vector2.INF:
				game.field.refresh(false)                                 # the day's trades are worked out again with the store in place
				var sv: Dictionary = {}
				for s2 in game.field.services:
					if str(s2.kind) == "store_house":
						sv = s2
				game.field.set_tool("select")
				await _click_world(Vector3((sv.at as Vector2).x, game.field.height(sv.at.x, sv.at.y) + 1.0, (sv.at as Vector2).y))
				var lines := []
				for bt in game.field.picker_box.find_children("Supply_*", "Button", true, false):
					lines.append((bt as Button).text.strip_edges())
				var good_words := lines.all(func(t): return t.contains("got ") or t.contains("nothing today") or t.contains("switched off"))
				var off_ok := true
				if not lines.is_empty():
					var first: Button = game.field.picker_box.find_children("Supply_*", "Button", true, false)[0]
					var nm := first.name
					await _click_control(first)
					await game.get_tree().process_frame
					var again := game.field.picker_box.find_child(nm, true, false) as Button
					off_ok = again != null and again.text.contains("switched off")
				oks = good_words and off_ok
				msg = "%d stall line(s): %s; after a click on the first: %s" % [lines.size(), " | ".join(PackedStringArray(lines)), "switched off" if off_ok else "NOT switched off"]
			print("Store click: %s: %s" % ["PASS" if oks else "FAIL", msg])
			game.get_tree().quit()
		if arg == "--carrycheck" and game.field and game.field.game_ui:   # issues 13 and 17: the carrying line by clicks; the coin tooltip
			var ok := true
			var notes := []
			var coin_tip: String = game.field.game_ui.detail("coin")
			if not coin_tip.split("\n")[2].contains("Poor families pay 0 rent"):
				ok = false
				notes.append("coin tip third line: " + coin_tip.split("\n")[2])
			var pbtn: Button = null
			for bt in game.field.game_ui.find_children("*", "Button", true, false):
				if (bt as Button).text.strip_edges() == "Production" and (bt as Button).is_visible_in_tree():
					pbtn = bt
			if pbtn == null:
				ok = false
				notes.append("no Production button")
			else:
				await _click_control(pbtn)
				await game.get_tree().process_frame
				var pr = game.field.game_ui.production
				if not pr.visible:                                   # under xvfb the window has no focus, and the first click on the bar is swallowed
					notes.append("first click swallowed, clicked again")
					await _click_control(pbtn)
					await game.get_tree().process_frame
				if not pr.visible:
					ok = false
					var hov := game.get_viewport().gui_get_hovered_control()
					notes.append("the Production button did not open the screen (mouse at %s, under it %s, modal %s, disabled %s)" % [str(game.get_viewport().get_mouse_position()), str(hov.get_path()) if hov else "nothing", str(game.get_viewport().gui_get_focus_owner()), str(pbtn.disabled)])
				var best := ""
				var bn := 0
				for g in game.field.trade_by.get(0, {}).get("carry", {}).get("goods", {}):
					var G: Dictionary = game.field.trade_by[0].carry.goods[g]
					var n := int(G.own) + int(G.porter) + int(G.mule) + int(G.cart)
					if n > bn:
						best = str(g)
						bn = n
				if best == "":
					notes.append("nothing carried on the last day")
				else:
					var gb: Button = null
					for bt in pr.goods_box.get_children():
						if bt is Button and (bt as Button).text.begins_with(pr._title(best)):
							gb = bt
					if gb == null:
						ok = false
						notes.append("no button for %s (screen open %s, %d goods: %s; Production button at %s)" % [best, str(pr.visible), pr.goods_box.get_child_count(), str(pr.goods_box.get_children().map(func(c): return c.text if c is Button else c.name).slice(0, 4)), str(pbtn.get_global_rect())])
					else:
						await _click_control(gb)
						await game.get_tree().process_frame
						var want: String = pr.carry_line([0], best)
						ok = ok and pr.good == best and want != "" and pr.summary.text.contains(want)
						notes.append("%s: '%s'" % [best, pr.summary.text.replace("\n", " | ")])
						if "--carrydebug" in OS.get_cmdline_user_args():
							notes.append("goods %s | carry %s" % [str(game.field.trade_by[0].get("goods", {}).get(best, {})), str(game.field.trade_by[0].carry.goods.get(best, {}))])
			print("Carry check: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(PackedStringArray(notes))])
			game.get_tree().quit()
		if arg.begins_with("--freshsave=") and game.field:        # piazza look run: after --freshstart --freshdays=N, save the game to this slot (a late save to play with --playtimes)
			game.field.save_game(arg.trim_prefix("--freshsave="))
			print("Fresh save: saved to slot '%s'" % arg.trim_prefix("--freshsave="))
		if arg.begins_with("--piazzaall=") and game.field:        # PL5: a picture of every piazza and piazzetta in the game from 26 m and from 12 m, saved to the folder as <tag><number>-<kind>.png; --piazzagrow enlarges each town's piazza first (two presses, with stone and coin given)
			var adir := arg.trim_prefix("--piazzaall=")
			var atag := ""
			for a5 in OS.get_cmdline_user_args():
				if a5.begins_with("--piazzatag="):
					atag = a5.trim_prefix("--piazzatag=") + "_"
			DirAccess.make_dir_recursive_absolute(adir)
			game.sun_follows = false
			game._set_time(11.5)
			for fr in 10:
				await game.get_tree().process_frame
			var an := 0
			for sv in game.field.services.duplicate():
				if not Towns.has_piazza(str(sv.kind)) or sv.has("site"):
					continue
				var grew := ""
				if OS.get_cmdline_user_args().has("--piazzagrow") and Towns.is_well(str(sv.kind)):
					var gb := Towns.book(int(sv.get("town", 0)))
					gb.purse = int(gb.purse) + 500
					gb.stock["stone"] = int(gb.stock.get("stone", 0)) + 500
					var r0 := Towns.radius_at(sv.at)
					var w1: String = game.field.enlarge_piazza(sv)
					var w2: String = game.field.enlarge_piazza(sv) if w1 != "" else ""
					grew = "; enlarge: '%s' then '%s', radius %.1f to %.1f" % [w1, w2, r0, Towns.radius_at(sv.at)]
					for fr in 6:
						await game.get_tree().process_frame
				var aat: Vector2 = sv.at
				var ay := float(sv.get("pad_y", PlotField.height_raw(aat.x, aat.y)))
				print("Piazza all: %d %s at %s, radius %.1f, %s, town %d on %s, %d gates%s" % [an, str(sv.kind), aat, Towns.radius_at(aat), "levelled" if sv.has("pad_y") else "on the ground", int(sv.get("town", 0)), game.field.isle_name(aat), game.field.piazza_gates(sv).size(), grew])
				for av in [["far", 26.0, -32.0], ["near", 12.0, -24.0]]:
					game.cam.set_view({"target": Vector3(aat.x, ay, aat.y), "yaw": 35.0, "pitch": float(av[2]), "dist": float(av[1]) + Towns.radius_at(aat), "fov": 45.0})
					for fr in 14:
						await game.get_tree().process_frame
					game.get_viewport().get_texture().get_image().save_png(adir + "/%s%d-%s-%s.png" % [atag, an, str(sv.kind), str(av[0])])
				if an == 0 and OS.get_cmdline_user_args().has("--stonework"):   # PL5: the stonework round the first piazza, from four sides, and every dock, ramp, yard and quay
					for qa in 4:
						game.cam.set_view({"target": Vector3(aat.x, ay, aat.y), "yaw": 35.0 + qa * 90.0, "pitch": -22.0, "dist": 24.0 + Towns.radius_at(aat), "fov": 45.0})
						for fr in 14:
							await game.get_tree().process_frame
						game.get_viewport().get_texture().get_image().save_png(adir + "/%sround-%d.png" % [atag, qa])
					var seen := {}
					for s2 in game.field.services:
						var k2 := str(s2.kind)
						if seen.has(k2) or Towns.has_piazza(k2) or s2.has("site"):
							continue
						seen[k2] = true
						var a2: Vector2 = s2.at
						game.cam.set_view({"target": Vector3(a2.x, PlotField.height_raw(a2.x, a2.y), a2.y), "yaw": 35.0, "pitch": -24.0, "dist": 22.0, "fov": 45.0})
						for fr in 14:
							await game.get_tree().process_frame
						game.get_viewport().get_texture().get_image().save_png(adir + "/%skind-%s.png" % [atag, k2])
				an += 1
			game.get_tree().quit()
		if arg.begins_with("--piazzashots") and game.field:       # piazza look run: with --freshstart --freshdays=N: the four views of town 0's levelled piazza (close and low at its wall and steps, 30 m, 80 m, 170 m), saved to --piazzashots=<dir>; --piazzatag=<name> goes in front of each file's name
			var pdir := arg.trim_prefix("--piazzashots").trim_prefix("=")
			var ptag := ""
			var pwhich := 0
			for a4 in OS.get_cmdline_user_args():
				if a4.begins_with("--piazzatag="):
					ptag = a4.trim_prefix("--piazzatag=") + "_"
				if a4.begins_with("--piazzatown="):
					pwhich = int(a4.trim_prefix("--piazzatown="))
			var psv = null
			for sv in game.field.services:
				if Towns.has_piazza(str(sv.kind)) and sv.has("pad_y") and int(sv.get("town", 0)) == pwhich and not sv.has("site"):
					psv = sv
					break
			if psv == null:
				print("Piazza shots: town %d has no levelled piazza" % pwhich)
			else:
				var pat: Vector2 = psv.at
				var py := float(psv.pad_y)
				var pout := Vector2.RIGHT                          # the way the land falls away most
				var plow := INF
				for k in 48:
					var d := Vector2.from_angle(TAU * k / 48.0)
					var r := Towns.rim(pat, TAU * k / 48.0) + 2.0
					var g := PlotField.height_raw(pat.x + d.x * r, pat.y + d.y * r)
					if g < plow:
						plow = g
						pout = d
				var pfl: Dictionary = game.field.pad_flights.get(game.field.services.find(psv), {})
				if OS.get_cmdline_user_args().has("--piazzaflat"):     # PL4: the same piazza lying on the ground (levelling off), to see its ragged edge
					Levelling.on = false
					game.field.services_changed()
					await game.get_tree().process_frame
					py = PlotField.height_raw(pat.x, pat.y)
					pfl = {}
				var ptop: Vector2 = pfl.get("top", pat + pout * Towns.rim(pat, pout.angle()))
				if pfl.has("out"):
					pout = pfl.out
				var pside := pout.rotated(deg_to_rad(42.0))
				var pyaw := rad_to_deg(atan2(pside.x, pside.y))
				var pviews := [["1-close", Vector3(ptop.x, py - 0.9, ptop.y), pyaw, -22.0, 15.0], ["2-30m", Vector3(ptop.x, py - 0.5, ptop.y), pyaw, -28.0, 30.0],
					["3-80m", Vector3(pat.x, py, pat.y), pyaw, -34.0, 80.0], ["4-170m", Vector3(pat.x, py, pat.y), pyaw, -40.0, 170.0]]
				game.sun_follows = false                               # the same late-morning sun in every picture
				game._set_time(11.5)
				if pfl.has("count") and ResourceLoader.exists("res://kit/people/walkers.res"):   # a villager standing on the fourth step (PL2: the steps "with a villager on it")
					var pwk: Dictionary = (load("res://kit/people/walkers.res") as Resource).get_meta("walkers")
					if pwk.has("man"):
						var pmm := MultiMesh.new()
						pmm.transform_format = MultiMesh.TRANSFORM_3D
						pmm.use_custom_data = true
						pmm.use_colors = true
						pmm.mesh = pwk.man.frames[-1]
						pmm.instance_count = 1
						var pstep := mini(4, int(pfl.count))
						var pon: Vector2 = ptop + pout * ((pstep - 0.5) * float(Levelling.cfg.step_tread))
						pmm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, atan2(pout.x, pout.y)), Vector3(pon.x, float(pfl.y) - pstep * float(Levelling.cfg.step_rise), pon.y)))
						pmm.set_instance_color(0, Color.WHITE)
						pmm.set_instance_custom_data(0, Color(0.3, 0.5, 0.7, 1.0))
						var pmi := MultiMeshInstance3D.new()
						pmi.multimesh = pmm
						var plook := ShaderMaterial.new()
						plook.shader = load("res://shaders/walkers.gdshader")
						pmi.material_override = plook
						game.field.add_child(pmi)
				for fr in 30:
					await game.get_tree().process_frame
				print("Piazza shots: piazza at %s, height %.2f, the land falls away towards %s (ground %.2f); stonework %s, wall style %s, %d stones in the wall last laid" % [pat, py, pout, plow, "new" if StoneWall.on else "old", StoneWall.style_name(), StoneWall.last_count])
				for v in pviews:
					game.cam.set_view({"target": v[1], "yaw": float(v[2]), "pitch": float(v[3]), "dist": float(v[4]), "fov": 45.0})
					for fr in 14:
						await game.get_tree().process_frame
					if pdir != "":
						DirAccess.make_dir_recursive_absolute(pdir)
						game.get_viewport().get_texture().get_image().save_png(pdir + "/%s%s.png" % [ptag, str(v[0])])
				if OS.get_cmdline_user_args().has("--piazzacheck"):      # enlarge, raise and lower each lay the wall again: the stone count must follow, and the same piazza must give the same stones twice
					var c0 := StoneWall.last_count
					game.field.services_changed()
					await game.get_tree().process_frame
					var same := StoneWall.last_count == c0
					var up_why: String = game.field.nudge_piazza(psv, true)
					await game.get_tree().process_frame
					var c_up := StoneWall.last_count
					var dn_why: String = game.field.nudge_piazza(psv, false)
					await game.get_tree().process_frame
					var c_dn := StoneWall.last_count
					var en_why: String = game.field.enlarge_piazza(psv)
					await game.get_tree().process_frame
					var c_en := StoneWall.last_count
					print("Piazza check: %s. Drawn twice: %d and %d stones. Raised ('%s'): %d. Lowered again ('%s'): %d. Enlarged ('%s'): %d" % ["PASS" if same and c_dn == c0 and c_up != c0 and (en_why != "" or c_en != c0) else "FAIL", c0, StoneWall.last_count if same else -1, up_why, c_up, dn_why, c_dn, en_why, c_en])
					game.cam.set_view({"target": pviews[1][1], "yaw": float(pviews[1][2]), "pitch": float(pviews[1][3]), "dist": 34.0, "fov": 45.0})
					for fr in 14:
						await game.get_tree().process_frame
					if pdir != "":
						game.get_viewport().get_texture().get_image().save_png(pdir + "/%s5-enlarged.png" % ptag)
				if OS.get_cmdline_user_args().has("--piazzatime"):       # frame time with the stonework old and new, taking turns, in the 30 m and the 170 m view
					for v in [pviews[1], pviews[3]]:
						game.cam.set_view({"target": v[1], "yaw": float(v[2]), "pitch": float(v[3]), "dist": float(v[4]), "fov": 45.0})
						var sums := {false: [], true: []}
						for rep in 3:
							for mode in [false, true]:
								StoneWall.on = mode
								game.field.services_changed()
								for fr in 12:
									await game.get_tree().process_frame
								var t0 := Time.get_ticks_usec()
								for fr in 30:
									await game.get_tree().process_frame
								(sums[mode] as Array).append((Time.get_ticks_usec() - t0) / 30000.0)
						print("Piazza time: view %s: old %s ms a frame, new %s ms a frame (three turns each)" % [str(v[0]), str((sums[false] as Array).map(func(x): return snappedf(x, 0.1))), str((sums[true] as Array).map(func(x): return snappedf(x, 0.1)))])
			game.get_tree().quit()
		if arg.begins_with("--tartanashow") and game.field:       # B1 (piazza look plan): with --freshstart --freshdays=N: a gozzo, a tartana and a leudo side by side at the first dock, a tartana beached, and the boatyard; pictures to --tartanashow=<dir>
			var tdir := arg.trim_prefix("--tartanashow").trim_prefix("=")
			var tdock = game.field._dock_of(0)
			var tw: Vector2 = Towns.book(0).at
			var ta: Vector2 = tw
			var tout := Vector2.RIGHT
			var treach := 0.0
			if tdock != null:
				ta = tdock.at
				tout = (tdock.get("dir", Vector2(1, 0)) as Vector2).normalized()
				treach = PlotField.dock_reach(tdock)
			else:
				var tsp = game.field.shore_point(tw)
				if tsp != null:
					tout = ((tsp as Vector2) - tw).normalized()
					ta = tsp
			var tside := Vector2(-tout.y, tout.x)
			var tyaw := rad_to_deg(atan2(tout.x, tout.y))
			var trow := [["gozzo_vela", 3.6], ["tartana", -4.6], ["leudo", -11.4]]
			for e in trow:
				var ln := BoatSizes.length(str(e[0]))
				var at: Vector2 = ta + tout * (treach - 5.0 + ln * 0.5) + tside * float(e[1])
				var bt := PropKit.add(game.field, str(e[0]), Vector3(at.x, 0.0, at.y), tyaw, "Afloat")
				if game.field.float_boat.is_valid():
					game.field.float_boat.call(bt)
				print("Tartana show: %s, %.2f m long as drawn (scale %.3f), at %s over %.1f m of water" % [str(e[0]), ln, BoatSizes.scale(str(e[0])), at, -PlotField.height(at.x, at.y)])
			var tbeach: Vector2 = ta - tout * 2.0 + tside * 16.0         # on the shore beside the dock
			for k in 40:
				if PlotField.height(tbeach.x, tbeach.y) > 0.35:
					break
				tbeach -= tout * 0.5
			PropKit.add(game.field, "tartana", Vector3(tbeach.x, PlotField.height(tbeach.x, tbeach.y), tbeach.y), tyaw + 180.0, "Beached")
			PropKit.add(game.field, "gozzo_vela", Vector3(tbeach.x + tside.x * 7.0, PlotField.height(tbeach.x + tside.x * 7.0, tbeach.y + tside.y * 7.0), tbeach.y + tside.y * 7.0), tyaw + 180.0, "Beached")
			print("Tartana show: a tartana and a gozzo beached at %s; depth a tartana needs at a berth %.2f m, a leudo %.2f m" % [tbeach, Routes.depth_need("tartana"), Routes.depth_need("leudo")])
			var tmid: Vector2 = ta + tout * (treach + 3.0) - tside * 4.0
			var tviews := [["three-side", Vector3(tmid.x, 1.0, tmid.y), tyaw + 90.0, -24.0, 44.0], ["three-above", Vector3(tmid.x, 0.5, tmid.y), tyaw + 90.0, -72.0, 46.0],
				["beached", Vector3(tbeach.x + tside.x * 3.5, 1.5, tbeach.y + tside.y * 3.5), tyaw + 90.0, -20.0, 30.0]]
			for yd in game.field.town_boatyards(0):
				tviews.append(["boatyard", Vector3((yd.at as Vector2).x, PlotField.height((yd.at as Vector2).x, (yd.at as Vector2).y) + 1.0, (yd.at as Vector2).y), tyaw + 90.0, -24.0, 30.0])
				break
			for fr in 30:
				await game.get_tree().process_frame
			for v in tviews:
				game.cam.set_view({"target": v[1], "yaw": float(v[2]), "pitch": float(v[3]), "dist": float(v[4]), "fov": 45.0})
				for fr in 14:
					await game.get_tree().process_frame
				if tdir != "":
					DirAccess.make_dir_recursive_absolute(tdir)
					game.get_viewport().get_texture().get_image().save_png(tdir + "/%s.png" % str(v[0]))
			game.get_tree().quit()
		if arg.begins_with("--hullshow") and game.field and game.valley_sea:   # v1.167: one of each boat on the water, close up (before/after: --nohulls)
			var out_dir := arg.trim_prefix("--hullshow").trim_prefix("=")
			var w0: Vector2 = Towns.book(0).at
			var spots := []                                    # water a few metres deep near the town, then open water further out
			for r in range(20, 400, 4):
				for k in 24:
					var q := w0 + Vector2.from_angle(TAU * k / 24.0) * float(r)
					if game.field.height(q.x, q.y) < -2.5 and spots.size() < 3 and spots.all(func(o): return (o as Vector2).distance_to(q) > 26.0):
						spots.append(q)
				if spots.size() >= 3:
					break
			var far := (spots[0] as Vector2) + ((spots[0] as Vector2) - w0).normalized() * 140.0 if not spots.is_empty() else w0
			var show := [["gozzo", "Afloat", spots[0] if spots.size() > 0 else w0, "gozzo_calm"], ["tartana", "Afloat", spots[1] if spots.size() > 1 else w0, "tartana"],
				["leudo", "Afloat", spots[2] if spots.size() > 2 else w0, "leudo"], ["gozzo", "Afloat", far, "gozzo_swell"]]
			var nodes := []
			for e in show:
				var bt := PropKit.add(game.field, str(e[0]), Vector3((e[2] as Vector2).x, 0.0, (e[2] as Vector2).y), 35.0, str(e[1]))
				if game.field.float_boat.is_valid():
					game.field.float_boat.call(bt)
				nodes.append(bt)
			for fr in 20:
				await game.get_tree().process_frame
			print("Hull show: boats at %s; the sea is fed %d boats" % [str(show.map(func(e): return [e[3], e[2]])), int(game.valley_sea.mat.get_shader_parameter("boat_count"))])
			for i in show.size():
				var at: Vector2 = show[i][2]
				var dist := 9.0 if str(show[i][0]) == "gozzo" else 17.0
				game.cam.set_view({"target": Vector3(at.x, 0.3, at.y), "yaw": 200.0, "pitch": -38.0, "dist": dist, "fov": 50.0})
				for fr in 12:
					await game.get_tree().process_frame
				if out_dir != "":
					DirAccess.make_dir_recursive_absolute(out_dir)
					game.get_viewport().get_texture().get_image().save_png(out_dir + "/%s.png" % str(show[i][3]))
			game.get_tree().quit()
		if arg.begins_with("--hilllane") and game.field:          # v1.168: a lane up from a town's well and along the hillside (--hilllane=town id), for the inland plots' check and pictures
			var htid := int(arg.trim_prefix("--hilllane").trim_prefix("=")) if arg.contains("=") else 0
			var w0: Vector2 = Towns.book(htid).at
			var best := Vector2.RIGHT
			var bh := -INF
			for k in 32:                                         # the way the ground climbs highest within 100 m
				var d := Vector2.from_angle(TAU * k / 32.0)
				for r in [40.0, 70.0, 100.0]:
					var q: Vector2 = w0 + d * float(r)
					if game.field.height(q.x, q.y) > bh:
						bh = game.field.height(q.x, q.y)
						best = d
			var lane := []                                       # up from the well to about 15 m (or where it stops climbing)...
			var p0 := w0 + best * 12.0
			while game.field.height(p0.x, p0.y) < 15.0 and p0.distance_to(w0) < 200.0 and game.field.height(p0.x + best.x * 5.0, p0.y + best.y * 5.0) > game.field.height(p0.x, p0.y) - 0.5:
				lane.append(p0)
				p0 += best * 5.0
			lane.append(p0)
			var y0: float = game.field.height(p0.x, p0.y)
			var side := Vector2(-best.y, best.x)                 # ...then across the hillside, along the contour, 100 m
			var q0 := p0
			for k in 20:
				var g := Vector2(game.field.height(q0.x + 1.0, q0.y) - game.field.height(q0.x - 1.0, q0.y), game.field.height(q0.x, q0.y + 1.0) - game.field.height(q0.x, q0.y - 1.0)) * 0.5
				var t := Vector2(-g.y, g.x).normalized() if g.length() > 0.01 else side
				if t.dot(side) < 0.0:
					t = -t
				side = t
				q0 += t * 5.0
				q0 += g.normalized() * clampf((y0 - game.field.height(q0.x, q0.y)) / maxf(g.length(), 0.05), -2.0, 2.0) if g.length() > 0.01 else Vector2.ZERO
				lane.append(q0)
			game.field.plots.add_path(lane, false)
			game.field.refresh()
			var hl: Array = lane.map(func(q): return snappedf(game.field.height(q.x, q.y), 0.1))
			print("Hill lane: up towards %s, then along the hill at %.1f m; ground along it %s" % [str(best), y0, str(hl)])
			var lone := 0
			for hq in game.field._planned:                              # every plot planned, approved or not
				var on := false
				for q in lane:
					on = on or (hq.m as Vector2).distance_to(q) < 9.0
				lone += 1 if on and str(hq.get("kind", "")) != "annex" else 0
			print("Hill lane: %d plots along it; %d lane spots judged inland, %d too steep" % [lone, game.field.plots.inland_spots, game.field.plots.too_steep])
			if "--hillhouses" in OS.get_cmdline_user_args():      # for pictures: every plot along it approved with a family in it
				for hq in game.field._planned:
					var on2 := false
					for q in lane:
						on2 = on2 or (hq.m as Vector2).distance_to(q) < 9.0
					if on2 and str(hq.get("kind", "")) != "annex":
						Play.approved.append(hq.m)
						Play.approved_town.append(htid)
						Play.homes[Play.plot_id(hq)] = 1
				game.field.refresh()
				game.field.refresh(false)
			for a4 in OS.get_cmdline_user_args():
				if a4.begins_with("--hillshots="):                # an aerial and a close look, uphill, at the middle of the hillside lane
					var dir4 := a4.trim_prefix("--hillshots=")
					DirAccess.make_dir_recursive_absolute(dir4)
					var mid4: Vector2 = lane[mini(lane.size() - 1, lane.size() * 2 / 3)]
					var up_yaw := rad_to_deg(atan2(-best.x, -best.y))
					for v4 in [["aerial", -52.0, 95.0], ["close", -18.0, 34.0]]:
						game.cam.set_view({"target": Vector3(mid4.x, game.field.height(mid4.x, mid4.y) + 2.0, mid4.y), "yaw": up_yaw, "pitch": float(v4[1]), "dist": float(v4[2]), "fov": 50.0})
						for fr in 15:
							await game.get_tree().process_frame
						game.get_viewport().get_texture().get_image().save_png(dir4 + "/town%d_%s.png" % [htid, str(v4[0])])
					game.get_tree().quit()
		if arg.begins_with("--plotdump=") and game.field:         # v1.168: every house with its place, floor and base height, for choosing pictures
			var hs := []
			for hq in game.field.plots.houses:
				if str(hq.get("kind", "")) == "annex":
					continue
				hs.append({"m": [hq.m.x, hq.m.y], "floor_y": float(hq.get("floor_y", 0.0)), "low_y": float(hq.get("low_y", 0.0)), "town": int(hq.get("town", 0)), "floors": int(hq.get("floors", 2)), "built": game.field.house_nodes.has(str(hq.get("key", "")))})
			var fo := FileAccess.open(arg.trim_prefix("--plotdump="), FileAccess.WRITE)
			fo.store_string(JSON.stringify({"houses": hs, "inland_spots": game.field.plots.inland_spots, "too_steep": game.field.plots.too_steep, "wells": Towns.ids().map(func(t): return [Towns.book(t).at.x, Towns.book(t).at.y, str(Towns.book(t).name)])}))
			fo.close()
			print("Plot dump: %d houses, %d spots judged inland, %d too steep" % [hs.size(), game.field.plots.inland_spots, game.field.plots.too_steep])
			game.get_tree().quit()
		if arg == "--piazzaplots" and game.field:                 # v1.169: plots facing each piazza; none on a piazza or a lane
			if "--piazzanudge" in OS.get_cmdline_user_args():   # after raising the first piazza (the Raise button's own call)
				for sv in game.field.services:
					if Towns.is_well(str(sv.kind)) and sv.has("pad_y") and not sv.has("site"):
						var b0n := Towns.book(int(sv.get("town", 0)))
						b0n.purse = int(b0n.purse) + 500
						b0n.stock["stone"] = int(b0n.stock.get("stone", 0)) + 200
						var y0n := float(sv.pad_y)
						print("Piazza plots: raising the piazza: %s; %.1f m -> %.1f m" % [game.field.nudge_piazza(sv, true), y0n, float(sv.pad_y)])
						break
				game.field.refresh()
			var okp := true
			for fr in game.field.plots.fronts:
				var facing := 0
				var bad := 0
				for hq in game.field._usable:                              # the plots the game keeps (clear of placed things)
					if not bool(hq.get("front", false)):
						continue
					if PiazzaShape.edge_dist(fr.poly, hq.m) > 6.0:
						continue
					facing += 1
					var small := (hq.poly as Array).map(func(q): return (q as Vector2) + ((hq.c as Vector2) - q).normalized() * 0.12)
					for ko in game.field.plots.keep_out:
						if Plots._overlap(small, ko):
							bad += 1
					for q2 in [hq.m, hq.c]:
						if game.field.plots.lane_at(q2) != 0:
							bad += 1
				var opens := (fr.open as Array).count(true)
				okp = okp and facing > 0 and bad == 0
				print("Piazza plots: piazza at %.0f,%.0f: %d of %d edges open, %d plots facing it, %d on the piazza or a lane" % [(fr.at as Vector2).x, (fr.at as Vector2).y, opens, (fr.open as Array).size(), facing, bad])
			var all_front := 0
			var fronts_list := []
			for hq in game.field._usable:
				all_front += 1 if bool(hq.get("front", false)) else 0
				if bool(hq.get("front", false)):
					fronts_list.append(hq)
			for hq in game.field._planned:                              # frontage plots the game set aside, and what they touch
				if bool(hq.get("front", false)) and not game.field._usable.has(hq):
					var why := []
					for sv in game.field.services:
						if Plots._overlap(hq.poly, PlotField.service_shape(sv, float(Households.cfg.services.clear))):
							why.append(str(sv.kind))
					print("Piazza plots: a plot facing a piazza at %s is set aside: it touches %s" % [str((hq.m as Vector2).snapped(Vector2(0.1, 0.1))), str(why)])
			var overl := 0                                        # no two plots overlap
			for i in game.field._planned.size():
				for j in range(i + 1, game.field._planned.size()):
					var A: Dictionary = game.field._planned[i]
					var B: Dictionary = game.field._planned[j]
					if not (bool(A.get("front", false)) or bool(B.get("front", false))) or (A.c as Vector2).distance_to(B.c) > float(A.r) + float(B.r):
						continue
					var sa := (A.poly as Array).map(func(q): return (q as Vector2) + ((A.c as Vector2) - q).normalized() * 0.12)
					if Plots._overlap(sa, B.poly):
						overl += 1
			okp = okp and overl == 0
			print("Piazza plots: %d overlaps between a plot facing a piazza and another plot" % overl)
			if not fronts_list.is_empty():                       # approved with the brush, through the mouse's way in
				var c0: Vector2 = fronts_list[0].m
				game.cam.set_view({"target": Vector3(c0.x, game.field.height(c0.x, c0.y), c0.y), "yaw": 0.0, "pitch": -85.0, "dist": 60.0, "fov": 50.0})
				for fr2 in 5:
					await game.get_tree().process_frame
				game.field.set_tool("approve")
				var c3 := game.get_viewport().get_camera_3d()
				var spots: Array = fronts_list.map(func(hq): return c3.unproject_position(Vector3((hq.c as Vector2).x, game.field.height((hq.c as Vector2).x, (hq.c as Vector2).y), (hq.c as Vector2).y)))
				var dn := InputEventMouseButton.new()
				dn.button_index = MOUSE_BUTTON_LEFT
				dn.pressed = true
				dn.position = spots[0]
				var mv0 := InputEventMouseMotion.new()             # through the viewport: the game's own pointer moves with it
				mv0.position = spots[0]
				game.get_viewport().push_input(mv0, true)
				await game.get_tree().process_frame
				game.get_viewport().push_input(dn, true)
				for sp in spots:
					var mv := InputEventMouseMotion.new()
					mv.position = sp
					mv.button_mask = MOUSE_BUTTON_MASK_LEFT
					game.get_viewport().push_input(mv, true)
					await game.get_tree().process_frame
					await game.get_tree().process_frame
				var up := InputEventMouseButton.new()
				up.button_index = MOUSE_BUTTON_LEFT
				up.pressed = false
				up.position = spots[-1]
				game.get_viewport().push_input(up, true)
				for fr2 in 3:
					await game.get_tree().process_frame
				var appr := fronts_list.filter(func(hq): return Play.is_approved(hq)).size()
				print("Piazza plots: a brush stroke over the %d plots facing the piazza -> %d of them approved; %s" % [fronts_list.size(), appr, game.field.note])
				okp = okp and appr > 0
			var dump := {"plots": [], "lanes": [], "fronts": []}     # a plan view, drawn outside the game
			for hq in game.field._planned:
				dump.plots.append({"poly": (hq.poly as Array).map(func(q): return [q.x, q.y]), "front": bool(hq.get("front", false)), "kind": str(hq.get("kind", ""))})
			for ln in game.field.plots.lines:
				dump.lanes.append(Array(ln.pts).map(func(q): return [q.x, q.y]))
			for fr in game.field.plots.fronts:
				dump.fronts.append({"poly": Array(fr.poly).map(func(q): return [q.x, q.y]), "open": fr.open, "at": [fr.at.x, fr.at.y]})
			var fo := FileAccess.open("user://piazza_plots.json", FileAccess.WRITE)
			fo.store_string(JSON.stringify(dump))
			fo.close()
			print("Piazza plots: %s (%d piazzas, %d plots facing piazzas, %d plots in all)" % ["PASS" if okp and not game.field.plots.fronts.is_empty() else "FAIL", game.field.plots.fronts.size(), all_front, game.field._planned.size()])
			game.get_tree().quit()
		if arg.begins_with("--cornerlane=") and game.field:       # v1.165: a lane drawn out from the well at this angle (degrees), as a player would (before --cornercheck or --shots)
			var w0: Vector2 = Towns.book(0).at
			var ang := deg_to_rad(float(arg.trim_prefix("--cornerlane=")))
			var lane := []
			for k in 9:
				lane.append(w0 + Vector2.from_angle(ang) * (2.0 + k * 5.0))
			game.field.plots.add_path(lane, false)
			game.field.refresh()
			game.field.refresh(false)
		if arg == "--cornercheck" and game.field:                 # v1.165: do lanes meet each piazza at a corner?
			var okc := true
			var lines := []
			for sv in game.field.services:
				if not Towns.is_well(str(sv.kind)) or not sv.has("piazza_poly") or sv.has("site"):
					continue
				var poly: PackedVector2Array = sv.piazza_poly
				var base: PackedVector2Array = sv.get("piazza_base", poly)
				var at_corner := 0
				var ents: Array = sv.get("lane_entries", [])
				for e in ents:
					var ep := Vector2(float(e[0]), float(e[1]))
					var best := INF
					for v in poly:
						best = minf(best, ep.distance_to(v))
					at_corner += 1 if best < 1.5 else 0
				var a_b := absf(PiazzaShape._area(base))
				var a_p := absf(PiazzaShape._area(poly))
				var conv := PiazzaShape._convex(poly)
				okc = okc and conv and a_p >= a_b * 0.87
				var fl: Dictionary = game.field.pad_flights.get(game.field.services.find(sv), {})
				lines.append("well at %.0f,%.0f: %d corners (was %d), %d of %d lane crossings at a corner, area %.0f%% of the ground-made one, convex %s, steps %s" % [
					(sv.at as Vector2).x, (sv.at as Vector2).y, poly.size(), base.size(), at_corner, ents.size(), a_p / maxf(a_b, 1.0) * 100.0, str(conv), "at a lane" if fl.has("top") and ents.any(func(e): return Vector2(float(e[0]), float(e[1])).distance_to(fl.top) < 3.0) else ("down the steepest side" if not fl.is_empty() else "none")])
			for l in lines:
				print("Corner check: ", l)
			if "--cornerdebug" in OS.get_cmdline_user_args():
				for pa in game.field.plots.paths:
					var w: Vector2 = Towns.book(0).at
					var ds: Array = pa.pts.map(func(q): return snappedf((q as Vector2).distance_to(w), 0.1))
					print("Corner check: path of %d points, distances from the well %s, closed %s" % [pa.pts.size(), str(ds.slice(0, 12)), str(pa.closed)])
				print("Corner check: outline ", str(Towns.shape_of(Towns.book(0).at)))
				var dump := {"lanes": [], "wells": []}               # for a plan view drawn outside the game
				for ln in game.field.plots.lines:
					dump.lanes.append(Array(ln.pts).map(func(q): return [q.x, q.y]))
				for sv in game.field.services:
					if Towns.is_well(str(sv.kind)) and sv.has("piazza_poly"):
						dump.wells.append({"at": [sv.at.x, sv.at.y], "base": Array(sv.get("piazza_base", sv.piazza_poly)).map(func(q): return [q.x, q.y]), "poly": Array(sv.piazza_poly).map(func(q): return [q.x, q.y]), "entries": sv.get("lane_entries", [])})
				var fo := FileAccess.open("user://corner_dump.json", FileAccess.WRITE)
				fo.store_string(JSON.stringify(dump))
				fo.close()
				print("Corner check: plan written to ", ProjectSettings.globalize_path("user://corner_dump.json"))
			print("Corner check: %s" % ("PASS" if okc and not lines.is_empty() else "FAIL"))
			game.get_tree().quit()
		if arg.begins_with("--entrancetest") and game.field:      # plan P2 (with --freshstart --piazzamodel): roads to the piazza model's entrances, by clicks
			await of("piazzas")._entrance_test(arg.trim_prefix("--entrancetest").trim_prefix("="))
			game.get_tree().quit()
		if arg.begins_with("--housecard") and game.field:         # overnight 9: the house card, through the clicks, with pictures
			await of("screens")._house_card_test(arg.trim_prefix("--housecard").trim_prefix("="))
			game.get_tree().quit()
		if arg == "--laddertest" and game.field:                 # overnight 1: a ready house, through the clicks: one level on its card, one Upgrade, one payment
			game.field.set_tool("select")
			var ids: Array = game.field.ready_houses(0)
			var res := "no ready house"
			var ok := false
			if not ids.is_empty():
				var hid := str(ids[0])
				var h = null
				for hq in game.field.plots.houses:
					if game.field.house_id(hq) == hid:
						h = hq
				var b0 := Towns.book(0)
				b0.purse = int(b0.purse) + 500
				for g in ["stone", "wood", "lime", "tiles", "clay"]:
					b0.stock[g] = int(b0.stock.get(g, 0)) + 50
				var lv0 := int(game.field.households.house_levels.get(hid, 1))
				var fams0: int = game.field.fam_by_house.get(hid, []).size()
				game.cam.set_view({"target": Vector3((h.m as Vector2).x, float(h.get("floor_y", 0.0)) + 4.0, (h.m as Vector2).y), "yaw": 30.0, "pitch": -40.0, "dist": 30.0, "fov": 50.0})
				for fr in 5:
					await game.get_tree().process_frame
				var c3 := game.get_viewport().get_camera_3d()
				var sp := c3.unproject_position(Vector3((h.c as Vector2).x, float(h.get("floor_y", 0.0)) + 3.0, (h.c as Vector2).y))
				for pressed in [true, false]:
					var ev := InputEventMouseButton.new()
					ev.button_index = MOUSE_BUTTON_LEFT
					ev.position = sp
					ev.pressed = pressed
					game.field._unhandled_input(ev)
				await game.get_tree().process_frame
				var card: String = ""
				var ups := []
				var todo: Array = game.field.picker_box.get_children()
				while not todo.is_empty():
					var c: Node = todo.pop_front()
					todo.append_array(c.get_children())
					if c is Label and (c as Label).is_visible_in_tree():
						card += (c as Label).text + "\n"
					if c is Button and (c as Button).text.contains("Upgrade") and not c is CheckBox:
						ups.append(c)
				var levels_on_card := card.count("L%d " % lv0)
				var stock0: Dictionary = b0.stock.duplicate()
				var purse0 := int(b0.purse)
				if ups.size() == 1:
					await _click_control(ups[0])
				await game.get_tree().process_frame
				var lv1 := int(game.field.households.house_levels.get(hid, 1))
				var spent := {}
				for g in stock0:
					if int(stock0[g]) != int(b0.stock.get(g, 0)):
						spent[g] = int(stock0[g]) - int(b0.stock.get(g, 0))
				var want := {}
				var wc: Dictionary = game.field.upgrade_cost_in(0, lv0 + 1)
				for g in wc:
					want[g] = int(wc[g])
				var coin := purse0 - int(b0.purse)
				ok = of("screens").picked_ok(game.field, hid) and levels_on_card == 1 and ups.size() == 1 and lv1 == lv0 + 1 and spent == want and coin == int(Households.cfg.ladder.coin.get(str(lv0 + 1), 0))
				res = "house %s level %d with %d families: card shows the level %d time(s) and %d Upgrade button(s); after Upgrade level %d, paid %s and %d coin (the cost is %s once)" % [hid, lv0, fams0, levels_on_card, ups.size(), lv1, str(spent), coin, str(want)]
			print("Ladder test: %s: %s" % ["PASS" if ok else "FAIL", res])
			game.get_tree().quit()
		if arg == "--moverscheck" and game.field:               # follow-on D: how many movers at each hour, and what they cost a frame
			MoversView.on = true
			game.field.movers.dirty = true
			for fr in 3:
				await game.get_tree().process_frame
			print("Movers: %d trips worked out in %d ms" % [game.field.movers.trips.size(), game.field.movers.build_ms])
			var whys := {}                                        # v1.165: what the trips are for
			for t in game.field.movers.trips:
				var wy := str(t.get("why", "water or seller"))
				whys[wy] = int(whys.get(wy, 0)) + 1
			print("Movers: trips by what they are for: %s; houses going up %d" % [str(whys), game.field.sites.size()])
			var by_kind := {}                                     # v1.290: how long the ways are, and how many walk faster to be home by dawn
			for t in game.field.movers.trips:
				var kd := str(t.kind)
				if not by_kind.has(kd):
					by_kind[kd] = {"n": 0, "sum": 0.0, "max": 0.0, "hurry": 0, "fastest": 0.0}
				var B: Dictionary = by_kind[kd]
				B.n += 1
				B.sum += float(t.len)
				B.max = maxf(float(B.max), float(t.len))
				B.fastest = maxf(float(B.fastest), float(t.speed))
				if float(t.speed) > Movers.speed_of(kd) + 0.001:
					B.hurry += 1
			for kd in by_kind:
				var B: Dictionary = by_kind[kd]
				print("Movers: %s: %d trips, way %.0f m on average, %.0f m the longest; usual pace %.2f m/s; %d hurry to be home by dawn (fastest %.2f m/s)" % [kd, int(B.n), float(B.sum) / maxf(1.0, float(B.n)), float(B.max), Movers.speed_of(kd), int(B.hurry), float(B.fastest)])
			for a2 in OS.get_cmdline_user_args():
				if a2.begins_with("--moverstress="):            # many movers: every trip repeated N times through the day
					var base: Array = game.field.movers.trips.duplicate()
					for k in range(1, int(a2.trim_prefix("--moverstress="))):
						for t in base:
							var c: Dictionary = t.duplicate()
							c.start = fmod(float(t.start) + k * 7.0, 180.0)
							c.end = float(c.start) + float(t.end) - float(t.start)
							game.field.movers.trips.append(c)
					game.field.movers.dirty = false
					print("Movers: stress: %d trips" % game.field.movers.trips.size())
			var day_s := float(Coin.cfg.rent.every_seconds)
			for ph in [0.05, 0.15, 0.3, 0.5, 0.7, 0.85]:
				Coin.clock = ph * day_s
				for fr in 3:
					await game.get_tree().process_frame
				print("Movers: at %.1f h: %s, update %d us a frame" % [game.field.day_hour(), str(game.field.movers.counts()), game.field.movers.frame_us])
			game.get_tree().quit()
		if arg == "--switchtest" and game.field and game.field.game_ui:   # Adam's bug 2: press every Test tools switch twice (on, then back)
			for fr in 3:
				await game.get_tree().process_frame
			if game.field.game_ui.test_window != null and not game.field.game_ui.test_window.visible:
				(game.field.game_ui.test_btn as Button).pressed.emit()        # overnight 6: opened through its button, as the mouse does
			else:
				game.field.game_ui.set_test(true)
			for fr in 3:
				await game.get_tree().process_frame
			if game.field.game_ui.test_window != null and game._sw_count == 0:     # the filter box: only matching switches stay
				var tf: LineEdit = game.field.game_ui.test_filter
				tf.text = "sea"
				tf.text_changed.emit("sea")
				var shown := 0
				var wrong := 0
				for b2 in game.field.game_ui.test_window.find_children("*", "BaseButton", true, false):
					if b2.get_parent().get_parent() is ScrollContainer and (b2 as Control).visible:
						shown += 1
						if not ((b2 as Button).text + " " + (b2 as Button).tooltip_text).to_lower().contains("sea"):
							wrong += 1
				print("Switch test: filter 'sea' leaves %d switches, %d of them without 'sea'" % [shown, wrong])
				tf.text = ""
				tf.text_changed.emit("")
			var skip := ["Back to the town", "Paths and plots", "New game", "Game rules", "Quit", "Close", "Load", "Save", "Slot", "Autosave"]
			var roots: Array = [game.field.game_ui.test_window] if game.field.game_ui.test_window != null else [game.field.get_node("PlotUI"), game.get_node("UI")]
			var found := []
			while not roots.is_empty():
				var nd: Node = roots.pop_back()
				roots.append_array(nd.get_children())
				if nd is Button:
					found.append(nd)
			var tree := game.get_tree()
			for bt in found:
				if not is_instance_valid(bt):
					break
				var tx := (bt as Button).text.strip_edges()
				var id := tx.get_slice(":", 0).strip_edges()          # by its label: node paths change when the scene is rebuilt
				if skip.any(func(w): return tx.begins_with(w)) or game._sw_done.has(id) or not tx.contains(":"):
					continue                                            # only switches ("Name: state"); not layouts, views or actions
				game._sw_done[id] = true
				game._sw_count += 1
				for twice in 2:
					game._sw_last = tx
					(bt as Button).pressed.emit()          # a switch that rebuilds the scene ends this loop; the new scene carries on
					await tree.process_frame
					if not is_instance_valid(game) or not game.is_inside_tree():
						return
			print("Switch test: %d buttons pressed twice each, %d rebuilt the scene (%s)" % [game._sw_count, game._sw_rebuilt.size(), ", ".join(game._sw_rebuilt)])
			print("Switch test: done (any SCRIPT ERROR above is a fault)")
			game.get_tree().quit()
		if arg == "--isleclick" and game.field:                 # Adam's bug 1: a well on another island, placed through the mouse path
			var b0 := Towns.book(0)
			b0.purse = int(b0.purse) + 2000
			b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 100
			Boatyard.owned(b0, "tartana")
			b0.boats["tartana"] = int(b0.boats.get("tartana", 0)) + 1      # a spare boat for the test (the town's are all at work)
			var target := Vector2.INF
			var tname := ""
			for sp in Island.springs():
				var ii := Island.which(sp.x, sp.y)
				if ii > 0 and Chart.known(str(Island.isles[ii].name)) and game.field.services.all(func(o): return (o.at as Vector2).distance_to(sp) > 1.0):
					target = sp
					tname = str(Island.isles[ii].name)
					break
			var res := ""
			if target == Vector2.INF:
				res = "no free spring on a charted other island"
			else:
				var dock = game.field._dock_of(0)
				var kind := ""
				var lw := "no dock"
				for k in ["tartana", "leudo", "gozzo"]:
					if dock == null:
						break
					kind = k
					game.field.boat_plan = {"boat": k, "cargo": {"stone": 4}, "settlers": 1}
					lw = game.field.load_boat(dock)
					if lw == "":
						break
				game.field.place_kind = "fountain"
				game.field.set_tool("place")
				game.cam.set_view({"target": Vector3(target.x, game.field.height(target.x, target.y), target.y), "yaw": 30.0, "pitch": -50.0, "dist": 60.0, "fov": 50.0})
				for fr in 5:
					await game.get_tree().process_frame
				var c3 := game.get_viewport().get_camera_3d()
				var sp2 := c3.unproject_position(Vector3(target.x, game.field.height(target.x, target.y), target.y))
				var n0: int = game.field.services.size()
				var mv := InputEventMouseMotion.new()
				mv.position = sp2
				game.field._unhandled_input(mv)
				var hov := game.field._hover
				var pr := InputEventMouseButton.new()
				pr.button_index = MOUSE_BUTTON_LEFT
				pr.position = sp2
				pr.pressed = true
				game.field._unhandled_input(pr)
				var rl := pr.duplicate()
				rl.pressed = false
				game.field._unhandled_input(rl)
				var placed: bool = game.field.services.size() > n0 and Towns.is_well(str(game.field.services[-1].kind)) and Island.which((game.field.services[-1].at as Vector2).x, (game.field.services[-1].at as Vector2).y) > 0
				res = "%s: spring %s on %s, boat %s loaded ('%s'), mouse on the ground at %s (hover ok %s), note '%s'" % ["PASS" if placed else "FAIL", target, tname, kind, lw, hov, game.field._hover_ok, game.field.note]
			print("Island click: " + res)
			game.get_tree().quit()
		if arg == "--slopetest" and game.field:                  # follow-on A: where each building may stand, old rule against new
			var b0 := Towns.book(0)
			b0.purse = int(b0.purse) + 5000
			for g in ["stone", "wood", "lime", "tiles"]:
				b0.stock[g] = int(b0.stock.get(g, 0)) + 500
			var SR: Dictionary = Households.cfg.services.slope_rule
			var centre: Vector2 = Towns.book(0).at
			var best := {}
			for kind in ["store_house", "mule_stable", "cart_shed", "osteria", "olive_press", "chapel"]:
				var n_old := 0
				var n_new := 0
				var tried := 0
				for r in range(14, 70, 6):
					for k in 24:
						var p: Vector2 = centre + Vector2.from_angle(TAU * k / 24.0) * r
						tried += 1
						SR.on = false
						var w_old: String = game.field.place_service(kind, p, false, true)
						SR.on = true
						var w_new: String = game.field.place_service(kind, p, false, true)
						n_old += 1 if w_old == "" else 0
						n_new += 1 if w_new == "" else 0
						if w_new == "" and w_old != "":
							var lo := 1e9
							var hi := -1e9
							for c in PlotField.service_keep(kind, p):
								lo = minf(lo, game.field.height(c.x, c.y))
								hi = maxf(hi, game.field.height(c.x, c.y))
							if hi - lo > float(best.get(kind, {}).get("fall", 0.0)):
								best[kind] = {"at": p, "fall": hi - lo}
				print("Slope test: %s: %d of %d spots before, %d now%s" % [kind, n_old, tried, n_new, (", steepest newly allowed: %.1f m of fall at %s" % [float(best[kind].fall), best[kind].at]) if best.has(kind) else ""])
			print("Slope test: done")
			if "--shots" in " ".join(OS.get_cmdline_user_args()):      # for pictures: put the steepest of each down for real
				for kind in best:
					print("Slope test: placed %s at %s: '%s'" % [kind, best[kind].at, game.field.place_service(kind, best[kind].at)])
				game.field.refresh()
			else:
				game.get_tree().quit()
		if arg == "--floatcheck" and game.field:                 # issue 4: hull sizes, and old float height against the drawn surface
			for fr in 20:
				await game.get_tree().process_frame
			var seas: Array = [game.valley_sea] if game.valley_sea else []
			for sea in seas:
				var near := []
				var farr := []
				for f in sea.floats:
					if not is_instance_valid(f.node):
						continue
					var c: Vector2 = Vector2((f.base as Transform3D).origin.x, (f.base as Transform3D).origin.z)
					print("Float check: %s hull %.1f x %.1f m (half), %.0f m from the camera" % [str(f.node.name), float(f.half_len), float(f.half_wid), c.distance_to(sea._cam_xz)])
					var sq := 0.0
					for k in 40:
						var t: float = float(sea.now()) + k * 0.25
						var dd: float = sea.height_at(c, t, false) - sea.height_at(c, t, true)
						sq += dd * dd
					(near if c.distance_to(sea._cam_xz) < 150.0 else farr).append(sqrt(sq / 40.0))
				print("Float check: old minus drawn height, rms over 10 s: near boats %s, far boats %s" % [str(near.map(func(x): return snappedf(x, 0.01))), str(farr.map(func(x): return snappedf(x, 0.01)))])
			game.get_tree().quit()
		if arg == "--whyno" and game.field:                      # issue 10: every reason the house cards give for a NO, counted
			var seen := {}
			for hq in game.field.plots.houses:
				if str(hq.get("kind", "")) == "annex":
					continue
				for ln in game.field.house_lines(hq).split("\n"):
					for part in ln.split(", "):
						if part.contains(" NO: "):
							var key := part.get_slice(": ", part.get_slice_count(": ") - 1) if false else part.substr(part.find(" NO: ") - 12 if part.find(" NO: ") > 12 else 0)
							seen[part.strip_edges()] = int(seen.get(part.strip_edges(), 0)) + 1
						elif part.ends_with(" NO") or part.contains(" NO,"):
							seen["(no reason) " + part.strip_edges()] = int(seen.get("(no reason) " + part.strip_edges(), 0)) + 1
			for k in seen:
				print("Why no: %d x %s" % [seen[k], k])
			game.get_tree().quit()
		if arg == "--ghosttest" and game.field:                  # issue 14 (with --freshstart --freshdays=N): ghost, snap to a lane, turn, dry run
			var res := []
			var ok := true
			var kind := "store_house"
			PlotField.face_on = false                             # R8: this test is of the v1.147 rule (square to the map); --facetest covers facing a lane
			for kk in Households.cfg.services:
				var SK = Households.cfg.services[kk]
				if SK is Dictionary and SK.has("half") and PlotField.can_turn(kk) and not is_equal_approx(float(SK.half[0]), float(SK.half[1])) and Coin.cost_stone(kk) < 30:
					kind = kk
					break
			res.append("building: " + kind)
			var b0 := Towns.book(0)
			b0.purse = int(b0.purse) + 1000
			b0.stock["stone"] = int(b0.stock.get("stone", 0)) + 200
			b0.stock["wood"] = int(b0.stock.get("wood", 0)) + 200
			var lane: Array = Array(game.field.plots.lines[0].pts)
			var found := {}
			for i in range(2, lane.size() - 2, 3):
				var q: Vector2 = lane[i]
				var dq: Vector2 = ((lane[i + 1] as Vector2) - (lane[i - 1] as Vector2)).normalized()
				for sd in [1.0, -1.0]:
					for turn in [0, 1]:
						if found.has(turn):
							continue
						game.field.place_turn = turn
						var hov: Vector2 = q + Vector2(-dq.y, dq.x) * sd * 5.0
						var spot: Vector2 = game.field.place_spot(kind, hov)
						var n0: int = game.field.services.size()
						var p0: int = int(b0.purse)
						var why: String = game.field.place_service(kind, spot, false, true)
						if game.field.services.size() != n0 or int(b0.purse) != p0:
							ok = false
							res.append("a dry run changed the town!")
						if why != "":
							continue
						var nd: Dictionary = game.field.plots.nearest(spot)
						var sq: Array = PlotField.service_keep(kind, spot, 0.0, turn)
						var gap := 1e9
						for c in sq:
							gap = minf(gap, float(game.field.plots.nearest(c).dist))
						var real: String = game.field.place_service(kind, spot)
						var sv: Dictionary = game.field.services[-1]
						res.append("turn %d: snapped %.1f m from the lane's middle, nearest corner %.1f m from it, dry run ok, real placing '%s', turn kept %d" % [turn, float(nd.dist), gap, real, int(sv.get("turn", 0))])
						ok = ok and real == "" and int(sv.get("turn", 0)) == turn and gap >= game.field.plots.half_w - 0.05 and gap < game.field.plots.half_w + 2.0
						found[turn] = true
			if found.size() < 2:
				ok = false
				res.append("found no spot to try")
			var S: Dictionary = Households.cfg.services[kind]
			var k1: Array = PlotField.service_keep(kind, Vector2.ZERO, 0.0, 1)
			ok = ok and is_equal_approx(absf((k1[0] as Vector2).x), float(S.half[1])) and is_equal_approx(absf((k1[0] as Vector2).y), float(S.half[0]))
			res.append("a quarter turn swaps width and depth: %s" % str(k1))
			var hh: Dictionary = game.field.plots.houses[0]
			game.field.place_turn = 0
			var n1: int = game.field.services.size()
			var why2: String = game.field.place_service(kind, hh.c, false, true)
			ok = ok and why2 != "" and game.field.services.size() == n1
			res.append("on a house: '%s'" % why2)
			print("Ghost test: %s: %s" % ["PASS" if ok else "FAIL", " | ".join(res)])
			game.get_tree().quit()
		if arg == "--esctest" and game.field:                    # issue 2: the game opens on the neutral tool; Esc comes back to it from any tool
			var res := ["start " + game.field.tool]
			for t in ["draw", "approve", "place", "use", "delete"]:
				game.field.set_tool(t)
				if t == "draw":
					game.field.drawing = [Vector2(80, -50)]
				var ev := InputEventKey.new()
				ev.keycode = KEY_ESCAPE
				ev.pressed = true
				game.field._unhandled_input(ev)
				res.append("%s->%s%s" % [t, game.field.tool, "" if game.field.drawing.is_empty() else " (path kept!)"])
			var good: bool = res[0] == "start select" and res.slice(1).all(func(x): return str(x).ends_with("->select"))
			print("Esc test: %s: %s" % ["PASS" if good else "FAIL", ", ".join(res)])
			game.get_tree().quit()
		if arg == "--cutcheck" and game.field:                   # issue 1: a new game, the first well on Porto Vecchio's spring; every cut cell covered?
			var why: String = game.field.place_service("fountain", Vector2(66, -66))
			game.field.refresh()
			var cc: Array = game.field.cut_check()
			print("Cut check: well placed (%s); %d cut cells near piazzas, %d with no paving or wall over them %s" % ["ok" if why == "" else why, cc[0], cc[1], str(cc[2])])
			if OS.get_cmdline_user_args().has("--cutdebug"):
				var mr: Rect2 = game.field.maps_rect()
				var cx := int(mr.size.x / PlotField.CUT_CELL)
				for k in 16:
					var line := ""
					for rr in [8.0, 10.0, 10.5, 11.0, 12.0, 13.0, 14.0, 15.0]:
						var q: Vector2 = Vector2(66, -66) + Vector2.from_angle(TAU * k / 16.0) * float(rr)
						var m: Vector2 = PlotField.map_spot(q)
						var ci := int((m.y - mr.position.y) / PlotField.CUT_CELL) * cx + int((m.x - mr.position.x) / PlotField.CUT_CELL)
						line += " %s%.1f" % ["X" if game.field.cut[ci] != 0 else ".", PlotField.height_raw(q.x, q.y)]
					print("Cut debug: angle %3d:%s" % [k * 360 / 16, line])
				print("Cut debug: pad y %.2f, pads %s, segs with a wall to the hill %s" % [float(game.field.services[-1].get("pad_y", 0)), str(Levelling.pads), str(game.field.pad_walls)])
			print("Cut check: %s" % ("PASS" if cc[1] == 0 and why == "" else "FAIL"))
			if not "--shots" in " ".join(OS.get_cmdline_user_args()):
				game.get_tree().quit()
		if arg == "--waterdebug" and game.field:                 # issue 20: houses near a well, their water effort and why
			var town: Dictionary = game.field.households_town()
			var eff: Dictionary = game.field.households.house_efforts(town)
			for sv in game.field.services:
				if not Towns.is_well(str(sv.kind)):
					continue
				var a: Array = game.field.households._attach(sv.at, float(sv.get("y", 0.0)))
				print("Water: well at %s ground y %.2f pad %.2f r %.1f; lane point %d at %s y %.2f, attach effort %.0f" % [sv.at, float(sv.get("y", 0.0)), float(sv.get("pad_y", -1)), Towns.radius_at(sv.at), a[0], game.field.households._p[a[0]] if a[0] >= 0 else Vector2.ZERO, game.field.households._y[a[0]] if a[0] >= 0 else 0.0, a[1]])
				for h in town.houses:
					var d := (h.at as Vector2).distance_to(sv.at)
					if d < Towns.radius_at(sv.at) + 12.0:
						var ha: Array = game.field.households._attach(h.at, float(h.y))
						print("Water:   house %s %.1f m from the well, floor y %.2f, water effort %.0f (reach %d); its lane point %d y %.2f attach %.0f" % [h.id, d, float(h.y), float(eff.water.get(h.id, INF)), int(Households.cfg.needs.water.reach), ha[0], game.field.households._y[ha[0]] if ha[0] >= 0 else 0.0, ha[1]])
		if arg == "--nofixed":                               # R1: as before v1.173 (for the before picture): approved plots are planned again with the rest
			Play.fix_on = false
			Play.fixed = {}
		if arg.begins_with("--fixedonly="):
			game.fixed_only = arg.trim_prefix("--fixedonly=")
		if arg == "--leveltest" and game.field:                  # issue 12 (v1.142): with --freshstart: raise and lower the piazza, levels must stay
			of("piazzas")._level_test()
		if arg == "--savetest" and game.field:                   # v1.141: play (with --freshstart), save, load, compare
			of("saves_and_speed")._save_test()
		if arg == "--nopiazzaopen":                          # R3: as before v1.175: a piazza joins nothing (only the walk to its own well)
			Households.open_piazzas = false
		if arg == "--onehook":                               # R3: as before v1.175: a door or building hooks on to one lane point only
			Households.many_hooks = false
		if arg == "--splitannex":                            # R10: as before v1.182: an annex is drawn as its own box, outside the highlight
			PlotField.joined_boxes = false
		if arg == "--noramps":                               # R9: as before v1.181: a fixed boat on every ramp, no boat uses one, no base or landing
			PlotField.ramps_on = false
		if arg == "--noface":                                # R8: as before v1.180: a placed building stands square to the map
			PlotField.face_on = false
		if arg == "--backpaving":                            # A4: as v1.179 to v1.187: a back wall with a lane behind it is paved
			Plots.back_paving = true
		if (arg == "--backlanetest" or arg == "--backlaneonly") and game.field:   # A4 (v1.188): with --freshstart: a lane drawn behind a built row paves nothing at the backs
			of("rows_and_paving")._backlane_test(arg == "--backlaneonly")
		if arg == "--oldrows":                               # Part B: as before v1.347: rows end in scraps, backs are jagged (Test tools, "Tidier rows")
			PlotRows.off = true
		if arg == "--shortapron":                            # R7: as before v1.179: paving a fixed 1.4 m out from a house front, in plain cobbles
			Plots.apron_reach = false
		if arg == "--blockpaving":                           # R6: as before v1.178: the inside of a block of lanes is paved and levelled
			PlotField.block_paving = true
		if arg == "--pavinglanes":                           # R4: as before v1.176: a lane may be drawn across a piazza
			PlotField.paving_on = false
		if arg == "--aprontest" and game.field:                   # R7 (v1.179): with --freshstart: no bare ground between a house front and its lane
			of("rows_and_paving")._apron_test()
		if arg == "--facetest" and game.field:                    # R8 (v1.180): with --freshstart: buildings placed beside a slanting lane face it
			of("rows_and_paving")._face_test()
		if arg == "--ramptest" and game.field:                    # R9 (v1.181): with --freshstart: a fishing boat lives on a boat ramp
			of("piers_and_boats")._ramp_test()
		if arg == "--markettest" and game.field:                  # A1 (v1.183): with --freshstart: the Market tab's caps, by clicks, and saved
			of("piazzas")._market_test()
		if arg == "--directtest" and game.field:                  # A2 (v1.184): with --freshstart: the town with its stalls taken away, at the lowest level and one up
			of("piazzas")._direct_test()
		if arg == "--nodoors":                               # A2: no selling from the maker's door
			Trades.ready()
			Trades.cfg.direct.on = false
		if arg == "--piazzaedge" and game.field and not Engine.has_meta("pze"):   # plan P2: the ground round each piazza model's edge, for placing its entrances
			Engine.set_meta("pze", true)
			PlotField.piazza_model({})
			for M in PlotField.piazza_models.models:
				var ol: Array = JSON.parse_string(FileAccess.get_file_as_string(str(M.outline)))
				for i in ol.size():
					var a2 := Vector2(float(ol[i][0]), float(ol[i][1]))
					var b2 := Vector2(float(ol[(i + 1) % ol.size()][0]), float(ol[(i + 1) % ol.size()][1]))
					var mid := (a2 + b2) * 0.5
					var o := (mid - Vector2(float(M.at[0]), float(M.at[1]))).normalized()
					print("PZ %s edge %d mid %s len %.1f out %s | ground at 0, 2, 4, 8, 12 m out: %.1f %.1f %.1f %.1f %.1f (piazza %.1f)" % [str(M.name), i, str(mid.snapped(Vector2(0.1, 0.1))), a2.distance_to(b2), str(o.snapped(Vector2(0.01, 0.01))),
						game.field.height_raw(mid.x, mid.y), game.field.height_raw(mid.x + o.x * 2.0, mid.y + o.y * 2.0), game.field.height_raw(mid.x + o.x * 4.0, mid.y + o.y * 4.0), game.field.height_raw(mid.x + o.x * 8.0, mid.y + o.y * 8.0), game.field.height_raw(mid.x + o.x * 12.0, mid.y + o.y * 12.0), float(M.y)])
			game.get_tree().quit()
		if arg == "--gozzotest" and game.field:                   # A3 (v1.185): with --freshstart --freshdays=90: a town with no dock, reached by gozzo only
			of("piers_and_boats")._gozzo_test()
		if arg == "--anybeach":                              # A3: as before v1.185: any boat may be beached, the sender needs a dock
			Routes.ready()
			Routes.cfg.beach.on = false
		if (arg == "--piazzettatest" or arg == "--piazzettaonly") and game.field:   # B1 (v1.186): with --freshstart: a piazzetta on flat ground and one on a slope, beside the houses
			of("piazzas")._piazzetta_test(arg == "--piazzettaonly")
		if arg == "--pzmarkettest" and game.field:                 # B2 (v1.187): with --freshstart: houses out of reach of the main piazza are fed from a stall on a piazzetta
			of("piazzas")._pzmarket_test()
		if arg == "--b5test" and game.field:                       # B5 (v1.192): with --freshstart, under xvfb: the piazzetta and this run's other tools reached by input events only
			of("piazzas")._b5_test()
		if arg == "--mulelocktest" and game.field:                 # mules plan C1 (v1.191): with --freshstart: lock a mule to the store house from its card
			of("carts_and_mules")._mulelock_test()
		if arg == "--carryordertest" and game.field:               # mules plan C2 (v1.193): with --freshstart: a day short of carrying, with no order and in order
			of("carts_and_mules")._carryorder_test()
		if arg == "--cartroadonly" and game.field and not Engine.has_meta("cro_done"):   # carts plan D1: for --savetest: a cart road along the far half of the Capraia shore, put in by the script
			Engine.set_meta("cro_done", true)
			var S0: Dictionary = Island.isles[0].cfg.sites
			var k0: Array = S0.keys()
			var r0: Dictionary = CartRoads.route(0, Vector2(S0[k0[0]].at[0], S0[k0[0]].at[1]), Vector2(S0[k0[1]].at[0], S0[k0[1]].at[1]))
			var far: Array = (r0.pts as Array).slice((r0.pts as Array).size() / 2)
			game.field.plots.add_path(CartRoads.thin(far), false, true)
			game.field.refresh()
			print("Cart road only: a cart road of %d points added; cart roads now %d" % [CartRoads.thin(far).size(), game.field.plots.paths.filter(func(pa): return bool(pa.get("cart", false))).size()])
		if arg == "--cartroadtest" and game.field:                 # carts plan D1 (v1.194): in a real window: the Cart road tool by input events; the Capraia road drawn click by click
			of("carts_and_mules")._cartroad_test()
		if arg == "--olddockhouse":                           # plan H3: the dockhouse placed as before v1.200
			PlotField.harbour_cfg().dockhouse.on_pier = false
		if arg == "--noberths" and game.field:                     # plan H2: no berth and depth rule
			game.field.berths_on = false
		if arg == "--nopiers":                                # plan H1: no Pier tool
			Piers.ready()
			Piers.cfg.on = false
		if arg == "--bartime" and game.field and not Engine.has_meta("bt"):   # plan T1: with --freshstart, no window: what the bar's numbers cost to work out
			Engine.set_meta("bt", true)
			for t_id in Towns.ids():
				var t0 := Time.get_ticks_usec()
				for k in 20:
					game.field.bar_facts(int(t_id))
				var F: Dictionary = game.field.bar_facts(int(t_id))
				print("Bar time: %s: %.2f ms for the bar's numbers (20 goes); families %d free %d; stuck %d: %s; %s" % [str(Towns.book(int(t_id)).name), (Time.get_ticks_usec() - t0) / 20000.0, int(F.families.total), int(F.families.free), (F.stuck as Array).size(), str((F.stuck as Array).map(func(x): return str(x.words).left(70))), str(F.boats.berths).left(60)])
		if arg == "--barpeek" and game.field and not Engine.has_meta("bpk"):   # plan T2: with --freshstart --freshdays=N, in a window: the bar with every picture showing (the town is lent a tartana and a leudo, and one stuck line), saved to --barshots=
			Engine.set_meta("bpk", true)
			of("screens")._bar_peek()
		if arg.begins_with("--layertest=") and game.field and not Engine.has_meta("lt_run"):   # v1.273: what each layer of the picture costs (scripts/layer_test.gd)
			Play.cfg["autosave"] = false
			if Engine.has_meta("lt_loaded"):
				Engine.set_meta("lt_run", true)
				LayerTest.start(game, game.field).run()
			else:
				Engine.set_meta("lt_loaded", true)
				game.field.load_game(arg.trim_prefix("--layertest="))
		if arg == "--buildbartest" and game.field and not Engine.has_meta("bbt"):   # build-bar plan (v1.272): with --freshstart, in a window: the tools' keys, the cards, pictures to --buildbarshots=
			Engine.set_meta("bbt", true)
			of("screens")._buildbar_test()
		if arg == "--smallstabletest" and game.field and not Engine.has_meta("sst"):   # plan M1 (v1.206): with --freshstart, under xvfb: the small stable built by the menu and clicks on a steep lane
			Engine.set_meta("sst", true)
			of("carts_and_mules")._smallstable_test()
		if arg == "--plotedittest" and game.field:                 # plan G1 (v1.204): with --freshstart, under xvfb: plots picked, dragged, merged, deleted, undone and approved by input events
			of("drawn_plots")._plotedit_test()
		if arg == "--waterlinetest" and game.field:                # plan W1 (v1.207): with --freshstart, under xvfb: a lane up the hill, the marking by the Roads tool, a house beyond the line through a save
			of("water")._waterline_test()
		if arg == "--cisterntest" and game.field:                  # plan W2 (v1.208): with --freshstart, under xvfb: a cistern by the Build menu beyond the water line, its houses, its cards, a save and a load
			of("water")._cistern_test()
		if arg == "--noquietown":                             # plan F1: a fishing family's own food comes out of its catch, as before v1.211
			Trades.quiet_own_off = true
		if arg == "--nocliffrule":                            # plan N2: lanes and land ways may run over cliffs, as before v1.210
			PlotField.cliff_rule_off = true
			Haul.ready()
			Haul.cfg["cliff_grade"] = 0.0
		if arg == "--nocisterns":                             # plan W2: a cistern feeds nobody, as before v1.208
			Cisterns.off = true
		if arg == "--cottagetest" and game.field:                  # v1.217: with --freshstart, under xvfb: a cistern by the Build menu, cottages round it, families, level 2, take one away, save and load. --cottageshots=<prefix>
			of("water")._cottage_test()
		if arg == "--nocottages":                             # v1.217: plots along the lane round a cistern, as before
			Cottages.off = true
		if arg == "--nowaterline":                            # plan W1: plots anywhere, as before v1.207
			WaterLine.off = true
		if arg == "--noplotedit":                             # plan G1: no Change plots tool
			PlotEdit.off = true
		if arg == "--notrack":                                # plan T3: no tracking of a good on the map
			Track.off = true
		if arg.begins_with("--track=") and game.field and not Engine.has_meta("trk_on"):   # plan T3: this good shown on the map from the start
			Engine.set_meta("trk_on", true)
			Track.toggle(arg.trim_prefix("--track="))
		if arg == "--trackfacts" and game.field and not Engine.has_meta("trk_f"):   # plan T3: with --freshstart: what tracking finds for every good in every town, and what making the marks costs
			Engine.set_meta("trk_f", true)
			of("live_goods")._track_facts()
		if arg.begins_with("--l6test") and game.field:            # L6 (v1.228): with --freshstart: the same game 30 days with live fish off, then on, side by side; timings; a stress test
			of("live_goods")._l6_test(arg.trim_prefix("--l6test").trim_prefix("="))
		if arg == "--u2test" and game.field:                      # U2 (v1.227): with --freshstart, under xvfb: three upgrades approved, their stone carried there, pictures, one called off
			of("live_goods")._u2_test()
		if arg == "--gathertest" and game.field:                  # v1.281: with --freshstart: lemons shown on the map; the pickers through a morning, pictures
			of("live_goods")._gather_test()
		if arg == "--l5test" and game.field:                      # L5 (v1.226): with --freshstart, under xvfb: live fish on and shown on the map; pictures through a day, every number adding up
			of("live_goods")._l5_test()
		if arg == "--w1test" and game.field:                      # W1 (v1.225): with --freshstart, under xvfb: a berth open, half sheltered and calm as walls go up, the unloading times, the tint while drawing, a save and a load
			of("piers_and_boats")._w1_test()
		if arg == "--l3test" and game.field:                      # L3 (v1.224): with --freshstart, under xvfb: a second pier beside the first, 10 days with live fish on, no boat across a deck; where each boat parks
			of("live_goods")._l3_test()
		if arg == "--l2check" and game.field:                     # L2 (v1.223): with --freshstart: the scripted town with live fish off, then on for some days; every fish counted, a save in the middle of the day
			of("live_goods")._l2_check()
		if arg == "--u1test" and game.field:                      # U1 (v1.222): with --freshstart, under xvfb: three upgrades approved, scaffolding, the old level while it stands, a save in the middle, the new level and height at the end
			of("live_goods")._u1_test()
		if arg == "--l4test" and game.field:                      # L4 (v1.221): with --freshstart, under xvfb: an L-shaped breakwall by the Build menu and clicks, boats round it, one that would shut the harbour refused, save and load
			of("piers_and_boats")._l4_test()
		if arg.begins_with("--runsame=") and game.field:         # speed plan F3: load a slot, (three: found the third town as L6 does), play N days, save to slot "same_out"
			if not Engine.has_meta("rs_loaded"):
				Engine.set_meta("rs_loaded", true)
				Engine.set_meta("pd_before", true)
				game.field.load_game(arg.trim_prefix("--runsame=").get_slice(",", 0))
				return
			of("saves_and_speed")._run_same(int(arg.get_slice(",", 1)), arg.contains("three"))
		if arg.begins_with("--looktour=") and game.field:       # v1.282: load a save and take pictures of its biggest town from a set of views and hours (into BORGO_OUT)
			if not Engine.has_meta("st_loaded"):
				Engine.set_meta("st_loaded", true)
				game.field.load_game(arg.trim_prefix("--looktour="))
				return
			of("pictures")._look_tour()
		if arg.begins_with("--playtimes=") and game.field:      # v1.274: play a loaded save in real frames and tell the longest
			if not Engine.has_meta("st_loaded"):
				Engine.set_meta("st_loaded", true)
				Engine.set_meta("pd_before", true)
				game.field.load_game(arg.trim_prefix("--playtimes="))
				return
			of("saves_and_speed")._play_times()
		if arg.begins_with("--speedtest=") and game.field:       # speed plan F1: load a slot, time the usual freezes, print a table; writes no save
			if not Engine.has_meta("st_loaded"):
				Engine.set_meta("st_loaded", true)
				Engine.set_meta("pd_before", true)               # (no scripted start after the load)
				game.field.load_game(arg.trim_prefix("--speedtest="))
				return
			of("saves_and_speed")._speed_test()
		if arg.begins_with("--nearplantest=") and game.field:    # speed plan F4: load a slot; on 20 roads, plan near the road and plan everything: compare
			if not Engine.has_meta("np_loaded"):
				Engine.set_meta("np_loaded", true)
				Engine.set_meta("pd_before", true)
				game.field.load_game(arg.trim_prefix("--nearplantest="))
				return
			of("saves_and_speed")._np_test()
		if arg.begins_with("--pdsave=") and game.field:          # plot drawing tests: after --freshstart, keep the town in a slot and quit (later runs load it: --pdload=)
			if game.field.get("_f2_skipped") != null:
				print("Draw only what changed: over the scripted game, steps skipped %s, drawn %s; redraw check faults: %d %s" % [str(game.field.get("_f2_skipped")), str(game.field.get("_f2_ran")), (game.field.get("f2_faults") as Array).size(), str(game.field.get("f2_faults")).left(400)])
			SaveGame.save(game.field, arg.trim_prefix("--pdsave="))
			print("Draw test: saved the town to slot " + arg.trim_prefix("--pdsave="))
			game.get_tree().quit()
		if arg == "--speedsteps" and game.field and Engine.has_meta("pd_loaded") and not Engine.has_meta("ss_done"):   # RC1: with --pdload=<slot>: is x10 safe? frames at each speed step
			Engine.set_meta("ss_done", true)
			of("saves_and_speed")._speed_steps()
		if arg.begins_with("--pdload=") and game.field and not Engine.has_meta("pd_loaded"):
			Engine.set_meta("pd_loaded", true)
			game.field.load_game(arg.trim_prefix("--pdload="))
			return
		if arg.begins_with("--t2shots=") and game.field and Engine.has_meta("pd_loaded"):   # T2: the new trees in the three-town game: pictures, frame time, a save and a load
			of("pictures")._t2_shots(arg.trim_prefix("--t2shots="))
		if arg == "--cornertest" and game.field and not Engine.has_meta("corner_done"):   # v1.310: with --play --freshstart, under xvfb: a zone's corner pulled while the town is still being redrawn
			Engine.set_meta("corner_done", true)
			of("drawn_plots")._corner_test()
		if arg == "--p1test" and game.field:                      # P1 (v1.220): with --freshstart, under xvfb: a road by clicks gets no plots; one side asked by a drag; approve; a road nearby; save and load
			of("drawn_plots")._p1_test()
		if arg.begins_with("--arrowshots=") and game.field:      # live goods L1 (v1.218): with --freshstart, under xvfb: fish shown on the map, Porto Vecchio's arrows in and out of its store house, with pictures
			of("live_goods")._arrow_shots(arg.trim_prefix("--arrowshots="))
		if arg == "--tracktest" and game.field:                    # plan T3 (v1.203): with --freshstart (the whole scripted game), under xvfb: a good tracked on the map by input events
			of("live_goods")._track_test()
		if arg == "--bartest" and game.field:                      # plan T1 (v1.201): with --freshstart (the whole scripted game), under xvfb (screen 1920x1080): the top bar by input events
			of("screens")._bar_test()
		if arg == "--dockhousetest" and game.field:                # plan H3 (v1.200): with --freshstart (the whole scripted game), under xvfb: the dockhouse on a pier by input events
			of("piers_and_boats")._dockhouse_test()
		if arg == "--dockhouserules" and game.field:               # plan H3: with --freshstart --freshdays=12, no window: an old save's shore dockhouse still counts
			of("piers_and_boats")._dockhouse_rules()
		if arg == "--berthtest" and game.field:                    # plan H2 (v1.199): with --freshstart (the whole scripted game), under xvfb: berths and depth by input events
			of("piers_and_boats")._berth_test()
		if arg == "--oldroutetest" and game.field:                 # plan H2: with --freshstart (the whole game), no window: a route from before v1.199 keeps sailing
			of("piers_and_boats")._oldroute_test()
		if arg == "--dumprocks" and game.field:                    # SEA2: the sea rocks' places, for tools/sea/cala_floor.py
			SeaRocks.place()
			var rl := []
			for r in SeaRocks.all.filter(func(x): return int(x.get("spot", 0)) == 0):   # (Cala's only: the floor picture is Cala's)
				rl.append({"x": (r.p as Vector2).x, "z": (r.p as Vector2).y, "s": float(r.s), "y": float(r.y), "top": float(r.top), "id": int(r.id)})
			var fw := FileAccess.open(ProjectSettings.globalize_path("res://kit/sea/cala_rocks.json"), FileAccess.WRITE)
			fw.store_string(JSON.stringify({"rocks": rl}))
			fw.close()
			print("Sea rocks written: %d" % rl.size())
			game.get_tree().quit()
		if arg == "--foodpicktest" and game.field and not Engine.has_meta("f1"):   # F1 (roofs run): with --freshstart, under xvfb: right-click each food in the food panel
			Engine.set_meta("f1", true)
			of("screens")._food_pick_test()
		if arg.begins_with("--spreadtest=") and game.field:      # T8: load a slot, play 30 sunrises with real frames between, print the state
			if not Engine.has_meta("sp_loaded"):
				Engine.set_meta("sp_loaded", true)
				Engine.set_meta("pd_before", true)
				game.field.load_game(arg.trim_prefix("--spreadtest="))
				return
			of("saves_and_speed")._spread_test()
		if arg == "--buildclick" and game.field and not Engine.has_meta("bc"):   # (diagnosis) Build -> Harbour -> Pier by clicks, after --freshstart
			Engine.set_meta("bc", true)
			for fr in 20:
				await game.get_tree().process_frame
			print("Build click: ", await _in_build("pier"))
			game.get_tree().quit()
		if arg == "--lighthouse" and game.field and not Engine.has_meta("lh"):   # Z1: place a lighthouse at the nearest spot to the first town the rules allow (3 m up or more), for pictures
			Engine.set_meta("lh", true)
			var lh_at: Vector2 = Towns.book(int(Towns.ids()[0])).at
			var lh_best := Vector2.INF
			var lh_bh := -1e9
			for lr in range(30, 140, 8):
				for lk in 24:
					var q: Vector2 = lh_at + Vector2.from_angle(TAU * lk / 24.0) * float(lr)
					var qh := PlotField.height(q.x, q.y)
					if lh_best == Vector2.INF and qh > 3.0 and game.field.place_service("lighthouse", q, false, true) == "":
						lh_bh = qh
						lh_best = q                              # the nearest spot to the town the rules allow
			var lh_why: String = game.field.place_service("lighthouse", lh_best) if lh_best != Vector2.INF else "no spot found"
			print("Lighthouse: placed at %s, %.1f m up: %s" % [str(lh_best), lh_bh, "placed" if lh_why == "" else lh_why])
			for ls in game.field.services:                          # the free upgrade: --lighthousetall raises it to 19.4 m and checks it goes only once
				if str(ls.kind) == "lighthouse" and "--lighthousetall" in OS.get_cmdline_user_args():
					var lr1: String = game.field.raise_lighthouse(ls)
					var lr2: String = game.field.raise_lighthouse(ls)
					print("Lighthouse upgrade: %s (level %d, second try: %s)" % ["PASS" if lr1 == "" and lr2 != "" and int(ls.level) == 2 else "FAIL", int(ls.get("level", 1)), lr2])
			for v in game.views:
				if str(v.name).begins_with("lh"):
					v.target = Vector3(lh_best.x, PlotField.height(lh_best.x, lh_best.y) + float(v.target.y), lh_best.y)
		if arg.begins_with("--osteria=") and game.field and not Engine.has_meta("os2"):   # OS2/OS3: make N piazza houses osterias (levels in turn, or ,L for all), for pictures; views os0..osN look at them
			Engine.set_meta("os_mk", int(Engine.get_meta("os_mk", 0)) + 1)
			if not " ".join(OS.get_cmdline_user_args()).contains("--loadtest=") or int(Engine.get_meta("os_mk")) == 2:
				Engine.set_meta("os2", true)
				of("fishing_and_osterias")._os_make(arg.get_slice("=", 1))
		if arg.begins_with("--rc3shots=") and game.field and not Engine.has_meta("rc3"):   # RC3: one landing watched, and nobody out at 02:00
			Engine.set_meta("rc3", true)
			of("live_goods")._rc3_shots(arg.trim_prefix("--rc3shots="))
		if arg == "--rc4card" and game.field and not Engine.has_meta("rc4c"):
			Engine.set_meta("rc4c", true)
			of("live_goods")._rc4_card()
		if arg.begins_with("--rc5graph=") and game.field and not Engine.has_meta("rc5"):
			Engine.set_meta("rc5", true)
			of("live_goods")._rc5_graph(arg.trim_prefix("--rc5graph="))
		if arg.begins_with("--rc5test=") and game.field and not Engine.has_meta("rc5"):
			Engine.set_meta("rc5", true)
			of("live_goods")._rc5_test(arg.trim_prefix("--rc5test="))
		if arg.begins_with("--rc4test=") and game.field and not Engine.has_meta("rc4"):   # RC4: every fishing house delivers to a store house or straight to a stall; the hour fish first reaches a stall
			Engine.set_meta("rc4", true)
			of("live_goods")._rc4_test(arg.trim_prefix("--rc4test="))
		if arg == "--rc1table":                               # RC1: a walk timed by the rules and by the drawn speed, by day and by night
			for wt in [[60.0, 10.0], [150.0, 10.0], [150.0, 17.5], [300.0, 9.0]]:
				var W := RealCarry.walk_table(float(wt[0]), float(wt[1]))
				var drawn := float(wt[0]) / Movers.speed_of("people")
				print("RC1 walk: %d m from %05.2f: %.1f real s by the rules, %.1f real s drawn; %.2f clock hours" % [int(wt[0]), float(wt[1]), float(W.real_s), drawn, float(W.rule_hours)])
			print("RC1 day: %.0f s, dawn %.1f, dusk %.1f, daylight %.0f s, night %.0f s; sunrise 9 is '%s'" % [float(Coin.cfg.rent.every_seconds), float(Coin.cfg.day.dawn_hour), float(Coin.cfg.day.dusk_hour), float(Coin.cfg.rent.every_seconds) * float(Coin.cfg.day.night_from), float(Coin.cfg.rent.every_seconds) * (1.0 - float(Coin.cfg.day.night_from)), NewTime.month_words(9)])
		if arg == "--ostest" and game.field:                       # OS3: 30 osteria fronts over different houses and levels, checked (with --loadtest=<a big town>: after its load)
			Engine.set_meta("os_pass", int(Engine.get_meta("os_pass", 0)) + 1)
			if not " ".join(OS.get_cmdline_user_args()).contains("--loadtest=") or int(Engine.get_meta("os_pass")) == 2:
				of("fishing_and_osterias")._os_test()
		if arg == "--ostestafter" and game.field:                  # OS3: with --loadtest=ostest: the same fronts after a load
			of("fishing_and_osterias")._os_test_after()
		if arg == "--boatyardplace" and game.field and not Engine.has_meta("byp"):   # Z2/Z3: a boatyard on the shore nearest the first town, for pictures (views by*)
			Engine.set_meta("byp", true)
			var by_at: Vector2 = Towns.book(int(Towns.ids()[0])).at
			var by_best := Vector2.INF
			for br in range(20, 160, 6):
				for bk in 32:
					var bq: Vector2 = by_at + Vector2.from_angle(TAU * bk / 32.0) * float(br)
					if by_best == Vector2.INF and game.field.place_service("boatyard", bq, false, true) == "":
						by_best = bq
			var by_why: String = game.field.place_service("boatyard", by_best) if by_best != Vector2.INF else "no spot found"
			print("Boatyard: placed at %s: %s" % [str(by_best), "placed" if by_why == "" else by_why])
			for bs in game.field.services:                          # --boatyardup: the free upgrade, and a second try that must be refused
				if str(bs.kind) == "boatyard" and "--boatyardup" in OS.get_cmdline_user_args():
					var b1: String = game.field.raise_boatyard(bs)
					var b2: String = game.field.raise_boatyard(bs)
					print("Boatyard upgrade: %s (level %d, second try: %s)" % ["PASS" if b1 == "" and b2 != "" and int(bs.level) == 2 else "FAIL", int(bs.get("level", 1)), b2])
			for v in game.views:
				if str(v.name).begins_with("by"):
					v.target = Vector3(by_best.x, PlotField.height(by_best.x, by_best.y) + float(v.target.y), by_best.y)
		if arg == "--k1test" and game.field:                       # K1: rocks round a pier and a breakwall, and a course round a rock
			of("piers_and_boats")._k1_test()
		if arg == "--pierrules" and game.field:                    # plan H1: with --freshstart, no window needed: piers by the rules, saved and read back
			of("piers_and_boats")._pier_rules()
		if arg == "--piertest" and game.field:                     # plan H1 (v1.198): with --freshstart, under xvfb: piers drawn through the real menu by input events
			of("piers_and_boats")._pier_test()
		if arg == "--nocartroads":                            # carts plan D1: no Cart road tool
			CartRoads.ready()
			CartRoads.cfg.on = false
		if arg == "--smokeburn" and game.field:                    # carts plan E1 (v1.197): with --freshstart --freshdays=12: days are played until a kiln burns lime; does it smoke that day?
			of("carts_and_mules")._smoke_burn()
		if arg == "--landroadtest" and game.field:                 # carts plan D3 (v1.196): with --freshstart, in a real window: a stone route by land along a cart road, set up by clicks
			of("carts_and_mules")._landroad_test()
		if arg == "--landrouteonly" and game.field and not Engine.has_meta("lro_done"):   # carts plan D3: for --savetest: a second town at Cala del Ceppo and a land route as an old save holds it
			Engine.set_meta("lro_done", true)
			var t2o := _found_ceppo()
			var e_old: float = game.field.land_effort_between(int(Towns.ids()[0]), t2o) if t2o >= 0 else INF
			var made_o: Dictionary = Routes.add(int(Towns.ids()[0]), t2o, "stone", "gozzo", game.field.docks_by_town(), {"land": true, "land_effort": e_old})
			of("carts_and_mules")._script_building("store_house", int(Towns.ids()[0]))   # (with no store house a town keeps only a small heap of stone)
			of("carts_and_mules")._script_building("mule_stable", int(Towns.ids()[0]))
			game.field.refresh(false)
			Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + 200
			print("Land route only: second town %d; a stone route by land over %d effort set up as an old save holds it: %s" % [t2o, roundi(e_old), "yes" if str(made_o.why) == "" else "NO: " + str(made_o.why)])
		if arg == "--nolandroads":                            # carts plan D3: land routes over open ground by mule and porter only, as before v1.196
			Haul.roads_on = false
		if arg == "--changeovertest" and game.field:               # carts plan D2 (v1.195): with --freshstart, in a real window: a cart shed built by clicks, its card read
			of("carts_and_mules")._changeover_test()
		if arg == "--nochangeover":                           # carts plan D2: the carts' spare work counts for every building site, as before v1.195
			Carrying.ready()
			Carrying.cfg.changeover.on = false
		if arg == "--nocarryorder":                           # mules plan C2: first come, first carried, as before v1.193
			Carrying.ready()
			Carrying.cfg.order.on = false
		if arg == "--nomulelocks":                            # mules plan C1: every lock ignored
			Carrying.ready()
			Carrying.cfg["locks"] = false
		if arg == "--nosecondwells":                          # B4: never asked: a later well always founds a town
			Towns.ready()
			Towns.cfg.second_well.on = false
		if (arg == "--secondwelltest" or arg.begins_with("--secondwellonly=")) and game.field:   # B4 (v1.190): with --freshstart: both answers on Giannutri's closest pair of springs
			of("piazzas")._secondwell_test(arg.trim_prefix("--secondwellonly=") if arg.begins_with("--secondwellonly=") else "")
		if arg == "--mainpiazzaonly":                         # B3: piazzettas do not count for the town level
			Towns.ready()
			Towns.cfg.piazza["total"] = false
		if arg == "--pzleveltest" and game.field:                  # B3 (v1.189): with --freshstart: a piazzetta lifts the town over a piazza threshold
			of("piazzas")._pzlevel_test()
		if arg == "--nopzstalls":                             # B2: no markets on piazzettas
			Towns.ready()
			Towns.cfg.piazzetta["stalls"] = false
		if arg == "--nopiazzettas":                          # B1: the piazzetta tool off
			Towns.ready()
			Towns.cfg.piazzetta.on = false
		if arg == "--nocaps":                                # A1: market selling caps off
			Market.ready()
			Market.on = false
		if arg == "--annextest" and game.field:                   # R10 (v1.182): with --freshstart: a house and its annex are one box and one highlight
			of("rows_and_paving")._annex_test()
		if arg == "--blocktest" and game.field:                   # R6 (v1.178): with --freshstart: a closed block of lanes has no paving and no levelling inside
			of("rows_and_paving")._block_test()
		if arg == "--pavingtest" and game.field:                  # R4 (v1.176): with --freshstart: a path clicked across the piazza is refused; one that ends at its edge is kept
			of("rows_and_paving")._paving_test()
		if arg == "--noround":                               # R2: as before v1.174: a lane runs straight through what stands there
			PlotField.round_on = false
		if arg == "--roundtest" and game.field:                  # R2 (v1.174): with --freshstart: a path clicked straight through a built row goes round it; no way round is refused
			of("rows_and_paving")._round_test()
		if arg == "--fixedtest" and game.field:                  # R1 (v1.173): with --freshstart: lanes behind and beside a built row, a lane deleted and redrawn, the piazza enlarged, save and load: every approved plot stays as it was
			of("rows_and_paving")._fixed_test()
		if arg == "--cargoshow" and game.field:                  # K4: each working boat loaded and empty, in a row off the first dock (for pictures)
			for sv in game.field.services:
				if str(sv.kind) != "dock" or sv.has("site"):
					continue
				var out: Vector2 = (sv.get("dir", Vector2(1, 0)) as Vector2).normalized()
				var side := Vector2(-out.y, out.x)
				var loads := {"gozzo_vela": {"fish": 8}, "tartana": {"stone": 10, "wood": 6, "wine": 4}, "leudo": {"stone": 16, "wood": 10, "coin": 4, "food": 6, "clothing": 4}}
				var k := 0
				for model in ["gozzo_vela", "tartana", "leudo"]:
					for full in [true, false]:
						var at: Vector2 = (sv.at as Vector2) + out * (40.0 + (0.0 if full else 22.0)) + side * (-22.0 + 22.0 * k)
						var boat := PropKit.add(game.field, model, Vector3(at.x, 0.0, at.y), rad_to_deg(atan2(side.x, side.y)), "Sailing")
						if game.field.float_boat.is_valid():
							game.field.float_boat.call(boat)
						if game.field.move_boat.is_valid():
							game.field.move_boat.call(boat, boat.transform)
						game.field._show_cargo(boat, model, loads[model] if full else {})
						print("Cargo show: %s %s at %s" % [model, "loaded" if full else "empty", at])
					k += 1
				break
		if arg == "--floorshow" and game.field:                  # ocean run W2: three gozzi in the shallows by the first dock (for pictures of their shadows)
			for sv in game.field.services:
				if str(sv.kind) != "dock" or sv.has("site"):
					continue
				var out2: Vector2 = (sv.get("dir", Vector2(1, 0)) as Vector2).normalized()
				var side2 := Vector2(-out2.y, out2.x)
				for k2 in 3:
					var at2: Vector2 = (sv.at as Vector2) + out2 * (6.0 + 5.0 * k2) + side2 * (7.0 + 3.0 * k2)
					var boat2 := PropKit.add(game.field, "gozzo_vela", Vector3(at2.x, 0.0, at2.y), rad_to_deg(atan2(out2.x, out2.y)) + 20.0 * k2, "Moored")
					if game.field.float_boat.is_valid():
						game.field.float_boat.call(boat2)
					print("Floor show: a gozzo at %s over %.1f m of water" % [at2, -PlotField.height(at2.x, at2.y)])
				break
		if arg == "--frametime" and game.field:                  # K6: the frame time readout on, for pictures
			game.field.show_frame_time()
		if arg == "--scripttime" and game.field:                 # K6: the game's own work each frame (scripts, no drawing): run with --headless
			for i in 60:
				await game.get_tree().process_frame
			var worst := 0.0
			var sum := 0.0
			var t_prev := Time.get_ticks_usec()
			for i in 300:
				await game.get_tree().process_frame
				var t_now := Time.get_ticks_usec()
				sum += float(t_now - t_prev)
				worst = maxf(worst, float(t_now - t_prev))
				t_prev = t_now
			print("Script time: %.2f ms a frame on average over 300 frames, worst %.1f ms (headless: no drawing; %d boats sailing, %d houses)" % [sum / 300000.0, worst / 1000.0, game.field._route_boats.size() + game.field._voyage_boats.size() + game.field._outpost_boats.size(), game.field.plots.houses.size()])
			var parts := {"play tick": func(): game.field._play_tick(0.016), "fishing boats": game.field._sail_boats, "trade ships": game.field._sail_trade_ships, "route boats": game.field._sail_route_boats,
				"voyages": game.field._sail_voyages, "outposts": game.field._sail_outposts, "courses": game.field._draw_courses, "building sites": func(): game.field._build_sites(0.016),
				"top bar and panels (twice a second in play)": game.field.game_ui.update, "main scene": func(): game._process(0.016), "camera": func(): game.cam._process(0.016)}
			var said := PackedStringArray()
			for pn in parts:
				var p0 := Time.get_ticks_usec()
				for i in 100:
					(parts[pn] as Callable).call()
				said.append("%s %.3f" % [pn, float(Time.get_ticks_usec() - p0) / 100000.0])
			print("Script time by part (ms a call): " + ", ".join(said))
			game.get_tree().quit()
		if arg == "--nostalllegs" and game.field:                # K5: stalls as before v1.99, for comparison pictures
			Households.cfg.services.stall_legs.on = false
			game.field.services_changed()
		if arg.begins_with("--growpiazza=") and game.field:      # L2, for pictures: the first well's piazza at this radius, whatever stands there
			for gs in game.field.services:
				if Towns.is_well(str(gs.kind)):
					gs["piazza_r"] = float(arg.trim_prefix("--growpiazza="))
					break
			game.field.refresh(true)
			game.field.refresh(false)
		if arg.begins_with("--alllevels=") and game.field:       # H1, for pictures: every family at this house level (levels cycle 1..N with --alllevels=mix)
			var want_l := arg.trim_prefix("--alllevels=")
			var li := 0
			var per_house := {}
			for key in game.field.households.levels.keys():
				var hid := str(key).get_slice("/", 0)
				if not per_house.has(hid):
					per_house[hid] = (li % Households.top_level()) + 1 if want_l == "mix" else int(want_l)
					li += 1
				game.field.households.levels[key] = per_house[hid]
			game.field.refresh(false)                               # once so the summary knows the levels,
			game.field.refresh(false)                               # once more so the houses are built to them
			var tally := {}
			for hh2 in game.field.plots.houses:
				if hh2.kind != "annex":
					var tk := "level %d, %d storeys" % [int(hh2.get("level", 0)), int(hh2.floors)]
					tally[tk] = int(tally.get(tk, 0)) + 1
			print("All levels: ", tally)
		if arg.begins_with("--popup=") and game.field:           # K3: open the pop-up of the first thing of a kind (for pictures): --popup=dock,routes
			var pp := arg.trim_prefix("--popup=").split(",")
			if pp[0] == "ready_house":                         # M6: the pop-up of the first house that is ready to upgrade
				for rh in game.field.plots.houses:
					if rh.kind != "annex" and Upgrades.ready.has(game.field.house_id(rh)):
						game.field.set_tool("use")
						game.field.picked = rh.m
						game.field._fill_picker()
						break
			if pp[0] == "level_house":                         # S5: the pop-up of the first house at a level: --popup=level_house,2
				var hl: Dictionary = game.field.households.evaluate(game.field.households_town()).reduce(func(acc, f): acc[str(f.house)] = maxi(int(acc.get(str(f.house), 1)), int(f.level)); return acc, {})
				for rh in game.field.plots.houses:
					if rh.kind != "annex" and int(hl.get(game.field.house_id(rh), 0)) == int(pp[1]):
						game.field.set_tool("use")
						game.field.picked = rh.m
						game.field._fill_picker()
						break
				pp = PackedStringArray(["-"])
			for sv in game.field.services:
				if str(sv.kind) == pp[0] and not sv.has("site"):
					if pp.size() > 1:
						game.field.dock_tab = pp[1]
					print("Popup: %s at %s, ground %.2f" % [pp[0], sv.at, game.field.height(sv.at.x, sv.at.y)])
					game.field.set_tool("use")
					game.field._fill_service_popup(sv)
					break
		if arg.begins_with("--playisland=") and game.field:      # J2: the first steps on another island, by script
			of("whole_game")._play_island(arg.trim_prefix("--playisland="))
		if arg == "--freezetest" and game.field:                   # plan Q1 (v1.216): with --freshstart --freshdays=N, in a window: freezes forced from each cause, by input where it can be
			of("saves_and_speed")._freeze_test()
		if arg == "--o1test" and game.field:                       # plan O1 (v1.215): with --freshstart --freshdays=40, in a window: osteria houses on a piazza and a piazzetta, by clicks
			of("fishing_and_osterias")._o1_test()
		if arg == "--o1pc" and game.field:                         # plan O1: the save the --o1test run made, loaded, then the pictures only (for the PC renderer)
			if game._save_test_before == "":
				game._save_test_before = "loading"
				game.field.load_game("osteriatest")
			else:
				of("fishing_and_osterias")._o1_pictures_only()
		if arg == "--f4night" and game.field:                      # plan F4: the save the --f4test run made, loaded, then the night pictures only
			if game._save_test_before == "":
				game._save_test_before = "loading"
				game.field.load_game("anchovytest")
			else:
				of("fishing_and_osterias")._f4_night_only()
		if arg == "--f4test" and game.field:                       # plan F4 (v1.214): with --freshstart --freshdays=N, in a window: an anchovy family and stall by clicks, a night, pictures
			of("fishing_and_osterias")._f4_test()
		if arg == "--f3test" and game.field:                       # plan F3 (v1.213): with --freshstart --freshdays=N, in a window: a fishing house's boat requirements on its card, by clicks
			of("fishing_and_osterias")._f3_test()
		if arg == "--f2test" and game.field:                       # plan F2 (v1.212): with --freshstart --freshdays=N, in a window: a fishing house's card by a click, and its boats
			of("fishing_and_osterias")._f2_test()
		if arg == "--f1test" and game.field:                       # plan F1 (v1.211): with --freshstart --freshdays=N, in a window: the fish chain opened through Production, by clicks
			of("fishing_and_osterias")._f1_test()
		if arg == "--gorgonatest" and game.field:                  # plan N2 (v1.210): after --playtest --chart --playisland=gorgona --playisland=gorgona_west
			of("fishing_and_osterias")._gorgona_test()
	for arg in OS.get_cmdline_user_args():
		if arg == "--households" and game.field:                 # each family's needs and wealth (v1.52)
			var t0 := Time.get_ticks_msec()
			var fams: Array = game.field.households.step(game.field.households_town())
			print(Households.report(fams))
			print("Households: worked out in %d ms" % (Time.get_ticks_msec() - t0))
		if arg.begins_with("--tool=") and game.field:            # choose a tool, for pictures (U1)
			game.field.set_tool(arg.trim_prefix("--tool="))
		if arg.begins_with("--group=") and game.field and game.field.game_ui:   # open a Build group's cards, for pictures (F3)
			game.field.game_ui.build_group = arg.trim_prefix("--group=")
			game.field.game_ui.cards_open = true
		if arg.begins_with("--showtown=") and game.field:        # P4: the top bar's town, for pictures (0 = the first town)
			var st_ids := Towns.ids()
			var st_i := int(arg.trim_prefix("--showtown="))
			if st_i < st_ids.size():
				game.field.show_town(int(st_ids[st_i]))
				var st_at: Vector2 = Towns.book(int(st_ids[st_i])).at   # M2: a view named "town" looks at that town's well
				for v in game.views:
					if str(v.name) == "town" or str(v.name).begins_with("town_"):   # R2: town_* views too
						v.target = Vector3(st_at.x, game.field.height(st_at.x, st_at.y) + float(v.target.y), st_at.y)
		if arg.begins_with("--production") and game.field and game.field.game_ui:   # P2: open the production screen, for pictures: --production=good,span,scope
			var pa := arg.trim_prefix("--production").trim_prefix("=").split(",")
			if pa.size() > 1:
				game.field.game_ui.production.span = int(pa[1])
			if pa.size() > 2:
				game.field.game_ui.production.scope = pa[2]
			game.field.game_ui.production.open(pa[0])
			if pa.size() > 3:                                    # the day under a pretend mouse: so many days back
				game.field.game_ui.production.chart._hover = maxi(0, game.field.game_ui.production.chart.count() - 1 - int(pa[3]))
				game.field.game_ui.production.chart.queue_redraw()
		if arg.begins_with("--chain=") and game.field and game.field.game_ui:   # v1.170: open the resource chain screen, for pictures: --chain=good
			game.field.game_ui.production.visible = false
			game.field.game_ui.chain.open(arg.trim_prefix("--chain="), [Towns.active])
		if arg == "--menu" and game.field and game.field.game_ui:      # v1.141: the menu open (save and load), for pictures
			game.field.game_ui.menu.visible = true
			game.field.game_ui._fill_saves()
		if arg.begins_with("--hover=") and game.field and game.field.game_ui:   # open a top-bar hover panel, for pictures
			game.field.game_ui._hover_id = arg.trim_prefix("--hover=")
			game.field.game_ui.hover_pin = true
		if arg == "--uicheck" and game.field and game.field.game_ui:   # is anything off the screen or cut off? (U1)
			await game.get_tree().process_frame
			await game.get_tree().process_frame
			game.field.game_ui.update()
			await game.get_tree().process_frame
			game.field.game_ui.check(game.field.game_ui)
			game.field.game_ui.check(game.field.get_node("PlotUI"))
		if arg == "--clicktest" and game.field:
			of("screens")._click_test()
		if arg == "--brushtest" and game.field:
			of("whole_game")._brush_test()
		if arg.begins_with("--shots="):
			of("pictures")._shots(arg.trim_prefix("--shots="))
		if arg.begins_with("--film="):
			of("pictures")._film(arg.trim_prefix("--film="))
