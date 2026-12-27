extends RefCounted
## A4: the whole game with a small town in it, closed again. tests/closing_test.gd starts this in a game of its own and looks at how that
## game ended; what is written here goes to user://closing.txt for it.
## Before it closes it names whatever would crash Godot as it closes (claude/engine-facts.md): a nameless function, "func(...): ...", kept by
## a static variable or by the drawing engine's signals, and a script's object kept on Engine. All three outlive the scripts.

const WELL := Vector2(66, -66)         # the spring in the port's cove, as in the scripted game
const LANE := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)]
const GO_WITH_THE_SCENE := ["RoofTiles.queue"]   # kept on purpose, and dropped by main.gd in its _exit_tree

var _seen := {}


func run(m) -> void:
	var f = m.field
	f.new_game()
	f.place_service("fountain", WELL)
	f.plots.add_path(LANE, false)
	f.refresh()
	for h in f._planned:                                        # every suggested plot along the lane, with a family in it
		if str(h.kind) != "annex":
			Play.approved.append(h.m)
			Play.approved_town.append(0)
			Play.homes[Play.plot_id(h)] = 1
	f.refresh()
	f.refresh(false)
	f.finish_steps()
	f.sea_path(Vector2(150, -60), Vector2(480, 120))            # a boat asks its way, so the map of the sea is kept
	for i in 2:
		await m.get_tree().process_frame
	var out := FileAccess.open("user://closing.txt", FileAccess.WRITE)
	out.store_line("town: %d homes, %d roofs waiting for their tiles, the map of the sea %s" % [f.house_nodes.size(), RoofTiles.queue.size(), "kept" if SeaLanes.is_set() else "NOT kept"])
	for k in kept():
		out.store_line("kept: " + k)
	out.close()
	m.get_tree().quit()


## Everything still kept that would crash the closing, by name.
func kept() -> PackedStringArray:
	var out := PackedStringArray()
	var scripts := {"main.gd": "res://scripts/main.gd"}
	for c in ProjectSettings.get_global_class_list():
		scripts[str(c["class"])] = str(c.path)
	for name in scripts.keys():                                   # F3: a script may be built on others (scripts/field/): those too
		var on: Script = (load(scripts[name]) as Script).get_base_script()
		while on != null:
			scripts[on.resource_path.get_file()] = on.resource_path
			on = on.get_base_script()
	for name in scripts:
		var s: Script = load(scripts[name])
		for p in s.get_property_list():
			if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(p.type) in [TYPE_NIL, TYPE_CALLABLE, TYPE_ARRAY, TYPE_DICTIONARY, TYPE_OBJECT]:
				var where := "%s.%s" % [name, p.name]
				if not where in GO_WITH_THE_SCENE and _nameless(s.get(p.name), 0):
					out.append("a nameless function in the static variable " + where)
	for sg in RenderingServer.get_signal_list():
		for con in RenderingServer.get_signal_connection_list(sg.name):
			if (con.callable as Callable).is_custom():
				out.append("a nameless function on RenderingServer." + str(sg.name))
	for k in Engine.get_meta_list():
		if Engine.get_meta(k) is Object:
			out.append("an object on Engine: " + str(k))
	return out


## Is there a nameless function in this, or in what it holds (four steps deep)?
func _nameless(v, deep: int) -> bool:
	if v is Callable:
		return (v as Callable).is_custom()
	if deep > 4:
		return false
	if v is Array and v.get_typed_builtin() in [TYPE_NIL, TYPE_CALLABLE, TYPE_ARRAY, TYPE_DICTIONARY, TYPE_OBJECT]:
		return v.any(func(x): return _nameless(x, deep + 1))
	if v is Dictionary:
		return v.values().any(func(x): return _nameless(x, deep + 1))
	if typeof(v) == TYPE_OBJECT and is_instance_valid(v) and v.get_script() != null and not (v is Script) and not _seen.has(v.get_instance_id()):
		_seen[v.get_instance_id()] = true
		for p in v.get_property_list():
			if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(p.type) in [TYPE_NIL, TYPE_CALLABLE, TYPE_ARRAY, TYPE_DICTIONARY] and _nameless(v.get(p.name), deep + 1):
				return true
	return false
