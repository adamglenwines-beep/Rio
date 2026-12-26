class_name LayerTest
extends Node
## v1.273: the picture built up one layer at a time (Adam, 19 Dec 2026), to see what each part costs.
## Test tools, "Layers drawn": steps from the bare island to everything, with the frame time readout to read beside it.
## --layertest=<save slot>: loads that save (autosave off) and prints, at several views, the time with each layer added,
## with each taken away, and --layerstill for the full picture only, with pictures (--layershots=<folder>/).
## Only drawing is changed: the town's rules run on as always.

const ORDER := ["land", "sea", "terraces", "ground plants", "trees", "roads and yards", "houses", "other buildings", "town life", "boats", "marks"]
var main: Node3D
var field: PlotField
var groups := {}
var hide := {}
var step := ORDER.size()                 # how many layers are drawn (all of them = the game as it is)


static func start(m: Node3D, f: PlotField) -> LayerTest:
	var t := LayerTest.new()
	t.name = "LayerTest"
	t.main = m
	t.field = f
	m.add_child(t)
	RenderingServer.frame_pre_draw.connect(t._apply)
	return t


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_apply):
		RenderingServer.frame_pre_draw.disconnect(_apply)


## Test tools: one more layer; after the last it starts again from the bare land. Returns what is drawn now.
func more() -> String:
	step = 1 if step >= ORDER.size() else step + 1
	show_only(ORDER.slice(step))
	return label()


func label() -> String:
	return "everything" if step >= ORDER.size() else ("land only" if step == 1 else "up to " + str(ORDER[step - 1]))


func _drawn(n: Node) -> bool:
	if n is GeometryInstance3D:
		return true
	for k in n.get_children():
		if _drawn(k):
			return true
	return false


## Every drawn part of the scene under the layer Adam would call it.
func sort_out() -> void:
	groups = {}
	for k in ORDER:
		groups[k] = []
	for o in [main, field]:
		var names := {}
		for pr in o.get_property_list():
			if int(pr.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				var val = o.get(pr.name)
				if typeof(val) == TYPE_OBJECT and is_instance_valid(val) and val is Node3D:
					names[val] = str(pr.name)
		for n in o.get_children():
			if not (n is Node3D) or n == field or not _drawn(n):
				continue
			groups[_layer_of(o, n, str(names.get(n, "")))].append([n, (n as Node3D).visible])


func _layer_of(o: Node, n: Node3D, v: String) -> String:
	var nm := str(n.name)
	if o == main:
		if nm in ["Sea", "IslandSeaBed"] or v == "sea_rocks_node":
			return "sea"
		if (nm.begins_with("Island") and nm != "IslandTrees" and nm != "IslandMarks") or nm.begins_with("Boulders") or nm in ["Ground", "Crags"]:
			return "land"
		if nm == "GroundCover":
			return "ground plants"
		if nm == "IslandTrees":
			return "trees"
		if v == "terrace_walls":
			return "terraces"
		return "houses" if nm.begins_with("@Node3D") else "marks"
	if v in ["lanes_mi", "bases_mi", "steps_mi", "yards_mi", "base_kit", "step_kit", "rows_mi", "empty_mi"]:
		return "roads and yards"
	if v in ["services_node", "works_node", "trade_props", "sites_node"]:
		return "other buildings"
	if v in ["life_mi", "life_props", "dress_mi", "pots_node", "live_view", "movers"]:
		return "town life"
	return "boats" if v in ["boats_node", "moored_node"] else "marks"


func show_only(hidden: Array) -> void:
	for k in groups:                                         # back as it was, then sorted afresh: a redraw makes new houses
		for e in groups[k]:
			if is_instance_valid(e[0]) and hide.has(k):
				(e[0] as Node3D).visible = e[1]
	hide = {}
	sort_out()
	for k in hidden:
		hide[k] = true


func _apply() -> void:                                      # each frame, as the game shows some of these again itself
	for k in hide:
		for e in groups[k]:
			if is_instance_valid(e[0]):
				(e[0] as Node3D).visible = false


# ---------------------------------------------------------------- --layertest

func _time(frames := 40, settle := 14) -> Array:
	Coin.clock = 1.0
	for i in settle:
		await get_tree().process_frame
	var vp := get_viewport().get_viewport_rid()
	var gpu := 0.0
	var cpu := 0.0
	var all := []
	var last := Time.get_ticks_usec()
	for i in frames:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		all.append((now - last) / 1000.0)
		last = now
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
	all.sort()                                               # the middle frame: one freeze does not spoil the number
	return [all[all.size() / 2], gpu / frames, cpu / frames, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]


func _say(view: String, kind: String, what: String, r: Array) -> void:
	print("LT\t%s\t%s\t%s\t%.1f\t%.1f\t%.1f\t%d" % ([view, kind, what] + r))


func run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var shots := ""
	var still := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--layershots="):
			shots = a.trim_prefix("--layershots=")
		still = still or a == "--layerstill"
	for i in 60:
		await get_tree().process_frame
	var t0: Vector2 = Towns.book(int(Towns.ids()[0])).at
	var t2: Vector2 = Towns.book(int(Towns.ids()[mini(2, Towns.ids().size() - 1)])).at
	print("LT\tview\tkind\twhat\tframe ms\tcard ms\tdraw orders ms\tdraw calls")
	for v in [["close", t0, 35.0, -30.0], ["usual", t0, 100.0, -36.0], ["high", t0, 260.0, -50.0], ["third town", t2, 100.0, -36.0], ["whole island", t0, 700.0, -40.0]]:
		var q: Vector2 = v[1]
		main.cam.set_view({"target": Vector3(q.x, field.height(q.x, q.y), q.y), "yaw": 72.0, "pitch": v[3], "dist": v[2], "fov": 45.0})
		show_only([])
		for i in 60:
			await get_tree().process_frame
		_say(v[0], "all", "everything", await _time(90))
		if shots != "":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(shots + str(v[0]).replace(" ", "-") + ".png")
		if still:
			continue
		for k in ORDER.size() + 1:
			show_only(ORDER.slice(k))
			_say(v[0], "add", "nothing (sky and panels)" if k == 0 else "+ " + str(ORDER[k - 1]), await _time())
		for k in ORDER:
			show_only([])
			_say(v[0], "base", "everything", await _time(24))
			show_only([k])
			_say(v[0], "without", k, await _time())
	get_tree().quit()
