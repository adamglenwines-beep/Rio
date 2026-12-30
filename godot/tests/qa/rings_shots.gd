extends RefCounted
## RINGS1 (30 Dec 2026): one picture for each tool, and a count of what is really marked with it in the running game. Only what the tool needs may be there, and never fish.
##   --play --plotdraw --askplots --qa=res://tests/qa/rings_shots.gd --out=DIR [--qasave=slot] [--only=name,name]
const QA := preload("res://tests/qa/qa.gd")
## name, the tool, the building or the work in hand, what may be marked (layers or kinds), camera if it is not the town's (--at): x, z, yaw, pitch, distance
const VIEWS := [
	["00-no-tool", "select", "", []],
	["01-roads", "draw", "", []],
	["01b-cart-road", "draw", "cart", []],
	["02-plots", "zone", "", []],
	["03-terraces", "terrace", "vines", []],
	["04-approve", "approve", "", []],
	["05-change-plots", "edit", "", []],
	["06-build-well", "place", "fountain", ["springs"]],
	["07-build-camp", "place", "outpost", ["stone", "woods"], 10, -58, 60, -52, 150],
	["08-build-stall", "place", "fish_stall", []],
	["09-decorations", "decor", "", []],
	["10-fill-a-gap", "gaps", "", []],
	["11-logistics", "logistics", "", []],
	["12-functions", "use", "", ["resources"]],
	["13-brush-fishing", "paint", "fishing", []],
	["14-brush-quarry", "paint", "quarry", ["stone"]],
	["15-brush-woodcutter", "paint", "woodcutter", ["woods"], 10, -58, 60, -52, 150],
	["16-brush-anchovies", "paint", "anchovy", ["anchovies"]],
	["17-brush-shellfish", "paint", "shellfish", ["shellfish"]],
	["18-far-off", "select", "", [], 40, -20, 20, -60, 430],
	["19-far-off-roads", "draw", "", [], 40, -20, 20, -60, 430],
]
var m


func run(m_) -> void:
	m = m_
	var f: PlotField = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	m.sun_follows = false
	m._set_time(float(QA.arg("hour", "11.0")))
	var only := QA.arg("only", "")
	var home := QA.arg("at", "84,-48,72,-40,175").split(",")
	var wrong := 0
	var done := 0
	var old := not MapLayers.cfg.has("marked")                 # (the same pictures of a version before this one: no counting)
	for v in VIEWS:
		if only != "" and not only.split(",").has(str(v[0]).get_slice("-", 0)):
			continue
		if v[1] == "place":
			f.place_kind = v[2]
		elif v[1] == "paint":
			f.brush_use = v[2]
		f.cart_mode = v[2] == "cart"
		f.set_tool(v[1])
		if v[1] == "terrace":
			f.terraces().choose(v[2])
		f.game_ui.cards_open = false
		f.game_ui.update()
		var C := Array(v).slice(4) if v.size() > 4 else Array(home)
		var at := Vector2(float(C[0]), float(C[1]))
		QA.look(m, Vector3(at.x, maxf(0.0, PlotField.height(at.x, at.y)) + 1.0, at.y), float(C[2]), float(C[3]), float(C[4]))
		m.get_viewport().disable_3d = true
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 1200:                # (the signs are looked at four times a second; the camera glides there)
			await m.get_tree().process_frame
		m.get_viewport().disable_3d = false
		await QA.snap(m, "%s/%s.png" % [QA.arg("out", "/tmp"), v[0]], 6)
		var S := _seen()
		var say := "Rings: %s: close by %s, round icons %s" % [v[0], S.near, S.far]
		if not old:
			done += 1
			var want: Array = v[3]
			var bad: Array = S.near.keys().filter(func(k) -> bool: return not want.has(k) and not want.has("springs" if k == "spring" else "resources"))
			var gone: Array = want.filter(func(k) -> bool: return not (S.near.has("spring") if k == "springs" else S.near.size() > 5 if k == "resources" else S.near.has(k)))
			if not bad.is_empty() or not gone.is_empty() or S.near.has("fishing") or S.far.has("Fish") or (float(C[4]) > 300.0) != (S.far.size() > 5):
				wrong += 1
				say += "  WRONG: too much %s, missing %s" % [bad, gone]
		print(say)
	print("Rings: %d tools looked at, %d wrong" % [done, wrong])
	m.get_tree().quit(1 if wrong > 0 else 0)


## What is marked now: {"near": kind -> how many rings, tints and signs, "far": name of a round icon -> how many}.
func _seen() -> Dictionary:
	var near := {}
	var far := {}
	for c in m.get_node("IslandMarks").get_children():
		if not c is Node3D or not (c as Node3D).visible:
			continue
		if c is Sprite3D:
			if (c as Sprite3D).modulate.a > 0.3:
				var nm := str(c.get_meta("label", "")).trim_prefix("♛ ").get_slice(" ", 0)
				far[nm] = int(far.get(nm, 0)) + 1
		elif c.has_meta("kind") or c.has_meta("layer"):
			var k := str(c.get_meta("kind", str(c.text) if c is Label3D else "rings and tints"))
			near[k] = int(near.get(k, 0)) + 1
	if m.field.springs_mi.visible:
		near["spring"] = int(near.get("spring", 0)) + 1
	return {"near": near, "far": far}
