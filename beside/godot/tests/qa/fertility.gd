extends RefCounted
## O13: what grows where, in the real game with its screen: the terrace tool with a crop in hand, the layer with its column of icons, the islands from far off.
##   --play --plotdraw --askplots --qa=res://tests/qa/fertility.gd --out=DIR [--hour=10.5] [--only=name,name] [--qasave=late]
## Each picture: name, what is shown (tool:crop = the terrace tool with it; layer:crop; "" = nothing), then x, z, yaw, pitch, distance.
const QA := preload("res://tests/qa/qa.gd")
const VIEWS := [
	["1-tool-vines", "tool:vines", 62, -36, 60, -38, 110],
	["2-tool-olives", "tool:olives", 62, -36, 60, -38, 110],
	["3-layer-lemons-all", "layer:lemons", 20, -10, 60, -58, 420],
	["4-close", "layer:vines", 58, -14, 60, -32, 36],
	["5-giannutri-vines", "layer:vines", 500, 160, 48, -50, 260],
	["6-giannutri-olives", "layer:olives", 500, 160, 48, -50, 260],
	["7-palmaria-salt", "layer:salt", 480, -240, 172, -50, 220],
	["8-gorgona-olives", "layer:olives", -40, -555, 45, -50, 280],
	["9-off", "", 62, -36, 60, -38, 110],
	["a-chart", "", 240, -180, 0, -62, 900],
	["c-card", "card:vines", 58, -18, 60, -38, 50],
	["b-evening", "layer:vines", 62, -36, 60, -38, 110],
]
var m


func run(m_) -> void:
	m = m_
	var f: PlotField = m.field
	m.sun_follows = false                                      # (the screen stays: it is part of what is looked at)
	m._set_time(float(QA.arg("hour", "10.5")))
	var t0 := Time.get_ticks_msec()
	while Fertility.picture.is_empty() and Time.get_ticks_msec() - t0 < 60000:
		await m.get_tree().process_frame
	print("Fert: the picture was there after %d ms: %s" % [Time.get_ticks_msec() - t0, not Fertility.picture.is_empty()])
	var only := QA.arg("only", "")
	var V: FertilityView = f.fertility_view
	for v in VIEWS:
		if only != "" and not only.split(",").has(str(v[0]).get_slice("-", 0)):
			continue
		if str(v[0]).begins_with("b"):
			m._set_time(19.0)
		if V.layer:
			V.put_away()
		f.set_tool("select")
		var what: PackedStringArray = str(v[1]).split(":")
		if what[0] == "tool":
			f.set_tool("terrace")
			f.terraces().choose(what[1])
		elif what[0] == "layer":
			V.toggle()
			if V.shown != what[1]:
				V.choose(what[1])
		elif what[0] == "card":                                 # a wall of vines, partly on the yellow, with its card
			for x in range(40, 76, 2):
				var s := Terraces.snap(Vector2(x, -8))
				var P: Variant = null if s.is_empty() or not Terraces.walls.is_empty() else Terraces.Draft.new(s.at, Callable(), s.K).along(1, 26.0)
				if P != null and P.ok:
					Terraces.add(P, {"crop": what[1]})
			print("Fert: a wall: %s" % str(Terraces.walls.map(func(w) -> Array: return [w.line[0], w.len, Fertility.of_wall(w, "vines")])))
			f.refresh()
			f.open_terrace(Terraces.walls[0])
		f.game_ui.update()
		var at := Vector2(v[2], v[3])
		var isle := Island.which(at.x, at.y)
		if isle > 0 and int(str(v[0])[0]) > 0 and not str(v[0]).begins_with("a"):
			Chart.see(str(Island.isles[isle].name))
			m._chart_look()
		QA.look(m, Vector3(at.x, maxf(0.0, PlotField.height(at.x, at.y)) + 1.0, at.y), float(v[4]), float(v[5]), float(v[6]))
		for i in 30:
			await m.get_tree().process_frame
		if not str(v[0]).begins_with("9"):                      # the pointer rests on the land in the middle
			Input.warp_mouse(Vector2(m.get_viewport().get_visible_rect().size) * Vector2(0.52, 0.44))
			for i in 6:
				await m.get_tree().process_frame
		await QA.snap(m, "%s/%s.png" % [QA.arg("out", "/tmp"), v[0]])
		print("Fert: %s, shown %s, on %.2f" % [v[0], V.shown, V._on])
	m.get_tree().quit()
