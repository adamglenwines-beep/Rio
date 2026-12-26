extends SceneTree
## V3 (25 Dec 2026): a saved town without the island's picture: only the game's rules and what they draw (lanes, yards, buildings, plants; plain
## boxes for houses). It opens in seconds and needs a third of the memory of the whole game, so rules and timings can be tried many times.
##   godot --headless --path godot -s tests/qa/light.gd -- --light=late --qa=res://tests/qa/freezes.gd

class Stand extends Node3D:                # stands in for main.gd: what the check scripts ask of it
	var field: PlotField
	var qa
	const VERSION := "light"

	func _process(_delta: float) -> void:
		field.night_pump()
		FreezeLog.frame(Records.today, str(Growth.speed), VERSION, _delta)


func _initialize() -> void:
	var slot := "late"
	var what := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--light="):
			slot = a.trim_prefix("--light=")
		if a.begins_with("--qa="):
			what = a.trim_prefix("--qa=")
	Play.on = true
	Households.ready()
	Towns.ready()
	Uses.ready()
	Play.ready()
	PlotField.hill = true
	Island.ready()
	PlotField.land = "island"
	Plots.isle_of = Island.which_at if Island.isles.size() > 1 else Callable()
	Plots.isle_box = Island.box_of if Island.isles.size() > 1 else Callable()
	TownBar.ready()
	FreezeLog.ready()
	if not SaveGame.load_into_statics(slot):
		print("Light: ", SaveGame.last_note)
		quit(1)
		return
	var m := Stand.new()
	var f := PlotField.new()
	m.field = f
	Kit.ready()
	var plain := ShaderMaterial.new()
	plain.shader = load("res://shaders/house_wall.gdshader") if ResourceLoader.exists("res://shaders/house_wall.gdshader") else null
	f.build_house = func(spec: Dictionary) -> Node3D:         # (the house itself, without its colours: doorsteps and dressing read its walls)
		var n := KitHouse.build(spec, {}, plain, {})
		n.position = spec.pos
		n.rotation_degrees.y = spec.get("rot", 0.0)
		f.add_child(n)
		return n
	f.building_hook = func(_root: Node3D, _which: String) -> void: pass
	f.reload = func(): pass
	var cover := GroundCover.new()
	cover.name = "GroundCover"
	cover.field = f
	cover.cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground.json"))
	m.add_child(cover)
	f.give_way = cover.give_way
	f.after_parts = [func(): cover._paint_wear(), func(): await cover.replant()]
	f.after_refresh = func():
		for p in f.after_parts:
			(p as Callable).call()
	m.add_child(f)
	root.add_child(m)
	if what != "":
		m.qa = load(what).new()
		m.qa.run.call_deferred(m)
