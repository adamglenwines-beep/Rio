extends "res://tests/qa/light_house.gd"
## LH1: pictures and the cost of it: boats that lie off the harbour at night, their lamp, the dock card, the dark lighthouse with its sign, the lit one with its beam, its card.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 -- --play --qa=res://tests/qa/lighthouse_shots.gd --out=<dir> --qasave=late --plotdraw --askplots
## --town=<id>: which harbour (0). --only=<a,b>: only these pictures.

var out := ""


func shot(nm: String, at: Vector3, yaw: float, pitch: float, dist: float, ui := false) -> void:
	if QA.arg("only") != "" and not nm in QA.arg("only").split(","):
		return
	QA.look(m, at, yaw, -pitch, dist)
	if m.get_node_or_null("UI") != null:
		m.get_node("UI").visible = ui
	if m.sea_map:
		m.sea_map.visible = ui
	f.get_node("PlotUI").visible = ui
	if m.field.game_ui != null:
		m.field.game_ui.visible = ui
	await QA.snap(m, "%s/%s.png" % [out, nm], 5)
	print("shot ", nm)


func run(m_) -> void:
	m = m_
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	out = QA.arg("out", "/tmp")
	DirAccess.make_dir_recursive_absolute(out)
	var tid := int(QA.arg("town", "0"))
	m.get_viewport().disable_3d = true
	for i in 6:
		await m.get_tree().process_frame
	_routes()
	print("light_shots: %.2f of the day" % f.day_phase())
	await _to(0.93)
	for i in 4:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = false
	var mid := Vector2.ZERO
	var n := 0
	var one := Vector2.INF
	for r in Routes.list:
		if r.has("go") and r.go.has("lies") and int(r.from) == tid:
			mid += r.go.lies.at
			n += 1
			if str(r.boat) == "tartana" or one == Vector2.INF:
				one = r.go.lies.at
	print("light_shots: %d boats of town %d lie off, %s" % [n, tid, str(_where().keys())])
	if n == 0:
		m.get_tree().quit(1)
		return
	mid /= n
	var town: Vector2 = Towns.book(tid).at
	var yaw := rad_to_deg(atan2(mid.x - town.x, mid.y - town.y))
	await shot("wait_far", Vector3(mid.x, 0, mid.y), yaw, 38.0, 190.0)
	await shot("wait_near", Vector3(one.x, 1, one.y), yaw + 50.0, 20.0, 34.0)
	var kinds := {}
	for r in Routes.list:
		if r.has("go") and r.go.has("lies") and not kinds.has(str(r.boat)):
			kinds[str(r.boat)] = true
			await shot("wait_" + str(r.boat), Vector3(r.go.lies.at.x, 1.2, r.go.lies.at.y), yaw + 70.0, 14.0, 20.0)
	f.open_dock_card(null if f._dock_of(tid) == null else f._dock_of(tid), tid)
	f.dock_tab = "boats"
	f.open_dock_card(null if f._dock_of(tid) == null else f._dock_of(tid), tid)
	await shot("card_dock", Vector3(mid.x, 0, mid.y), yaw, 38.0, 190.0, true)
	f.close_picker()
	# the lighthouse, dark (nobody free) and lit
	_light(tid)
	var L: Dictionary = {}
	for s in f.services:
		if str(s.kind) == "lighthouse" and int(s.get("town", 0)) == tid:
			L = s
	if L.is_empty():
		m.get_tree().quit(1)
		return
	var g: Vector3 = f._g3(L.at, 6.0)
	print("light_shots: keeper ", L.get("keeper", "nobody"), " lit ", Lighthouse.lit(tid))
	var k: String = str(L.get("keeper", ""))
	L.erase("keeper")
	Lighthouse._lit = {}
	Lighthouse._next = INF
	f.game_ui.visible = true
	for i in 3:
		f.game_ui.light_sign.look() if f.game_ui.light_sign != null else null
		await m.get_tree().process_frame
	await shot("sign", g, yaw + 180.0, 24.0, 90.0, true)
	L["keeper"] = k if k != "" else Play.plot_id(f.plots.houses[0])
	Lighthouse._lit = {tid: true}
	if f.game_ui.light_sign != null:
		f.game_ui.light_sign.look()
	var V: LighthouseView = f.get_node("Lighthouses")
	V._next = 0.0
	for i in 3:
		await m.get_tree().process_frame
	await shot("lit_far", g, yaw + 180.0, 40.0, 190.0)
	V._turn += 1.2
	await shot("lit_near", g + Vector3(0.0, 3.0, 0.0), yaw + 25.0, 14.0, 48.0)
	V._turn += 1.2
	await shot("lit_sea", g, yaw, 12.0, 110.0)
	f._fill_service_popup(L)
	await shot("card_light", g, yaw + 180.0, 30.0, 90.0, true)
	f.close_picker()
	if QA.has("cost"):
		m.field.game_ui.visible = false
		RenderingServer.viewport_set_measure_render_time(m.get_viewport().get_viewport_rid(), true)
		for view in [["near", 60.0, 18.0], ["far", 190.0, 40.0]]:
			QA.look(m, g, yaw + 180.0, -view[2], view[1])
			var was := {}
			for turn in 3:
				for what in ["none", "lamp", "beam", "light", "all"]:
					for key in V._lamps:
						V._lamps[key].get_child(0).visible = what != "none"
						V._lamps[key].get_child(1).visible = what != "none"
						V._lamps[key].get_node("Beam").visible = what in ["beam", "all"]
					LighthouseView.cfg.light.on = what in ["light", "all"]
					if V._light != null and not LighthouseView.cfg.light.on:
						V._light.visible = false
					for i in 3:
						await m.get_tree().process_frame
					var t := 0.0
					for i in 4:
						await m.get_tree().process_frame
						t += RenderingServer.viewport_get_measured_render_time_gpu(m.get_viewport().get_viewport_rid())
					was.get_or_add(what, []).append(t / 4.0)
			for what in was:
				was[what].sort()
				print("COST %s %s: %.1f ms (%.1f to %.1f)" % [view[0], what, was[what][1], was[what][0], was[what][-1]])
	m.get_tree().quit()
