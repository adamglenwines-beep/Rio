class_name Quality
extends RefCounted
## GS1 (28 Dec 2026): the graphics settings: what is chosen, where it is kept, and the ONE place that sets it (before: v1.273, three levels). Numbers and
## words: data/quality.json. The page in the Menu, with its clicks: graphics_page.gd. The choice is the player's, not the saved game's, so it lies on
## its own in user://graphics.json. Forward+ only.
## From anywhere:  Quality.set_one("sea", "plain")   sets one thing at once (names: data/quality.json)
##                 Quality.set_level("low")          a ready-made level
## Start words: --graphics=sea:plain,size:half   --quality=low    (for this run only: they are not kept)
## Nothing here runs by itself: all of it only at the start and after a choice.

const FILE := "user://graphics.json"
const OLD_FILE := "user://picture.json"                       # before GS1
const SAMPLES := "rendering/anti_aliasing/quality/msaa_3d"
const REACH := &"drawn_to"                                    # the group of everything that is drawn only up to a distance the settings change
static var cfg := {}
static var chosen := {}                                       # setting -> choice, only what is not "now"
static var _told := {"map": 4096, "filter": 3, "most": 0, "wait": true}      # what the engine was last told; at first what project.godot says
static var _walkers_sq := 0.0


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/quality.json"))
	chosen = read(FILE)
	if not FileAccess.file_exists(FILE) and FileAccess.file_exists(OLD_FILE):
		var was = JSON.parse_string(FileAccess.get_file_as_string(OLD_FILE))
		if was is Dictionary:
			chosen = sound(cfg.old.get(str(was.get("level", "")), {}))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="):
			var l := a.trim_prefix("--quality=")
			if cfg.levels.has(l) or cfg.old.has(l):
				chosen = sound(cfg.levels[l].set if cfg.levels.has(l) else cfg.old[l])
		elif a == "--nobrush":                                 # BRUSH1
			_note("brush", "off")
		elif a.begins_with("--graphics="):
			for one in a.trim_prefix("--graphics=").split(",", false):
				_note(one.get_slice(":", 0), one.get_slice(":", 1))
	_sums()


## What a settings file says. Whatever is missing, broken or unknown is as now.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var js := JSON.new()                                      # (JSON.parse_string would put a red line in the log for a broken file)
	return sound(js.data) if js.parse(FileAccess.get_file_as_string(path)) == OK else {}


static func sound(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in cfg.settings:
			var c = d.get(k)
			if c is String and c != "now" and cfg.settings[k].choices.has(c):
				out[k] = c
	return out


static func can() -> bool:
	return str(RenderingServer.get_current_rendering_method()) == "forward_plus"


# ---------------------------------------------------------------- what is chosen

## The choice of one setting ("now", "off" ...).
static func choice(setting: String) -> String:
	ready()
	return str(chosen.get(setting, "now"))


## The numbers of that choice. Without the PC renderer they are always as now.
static func numbers(setting: String) -> Dictionary:
	ready()
	return cfg.settings[setting].choices[choice(setting) if can() else "now"].do


static func on(setting: String) -> bool:
	return bool(numbers(setting).on)


## Which ready-made level this is; "" = none of them.
static func level() -> String:
	ready()
	var looks := {}
	for k in chosen:
		if not k in cfg.aside:
			looks[k] = chosen[k]
	for l in cfg.levels:
		if looks == cfg.levels[l].set:
			return l
	return ""


static func level_word() -> String:
	var l := level()
	return str(cfg.levels[l].word) if l != "" else str(cfg.words.own)


## One line for the fault report: only what is not as now.
static func told() -> String:
	ready()
	var out := PackedStringArray()
	for k in cfg.order:
		if chosen.has(k):
			out.append("%s %s" % [k, chosen[k]])
	return ", ".join(out)


# ---------------------------------------------------------------- choosing

static func _note(setting: String, to: String) -> bool:
	if not cfg.settings.has(setting) or not cfg.settings[setting].choices.has(to):
		return false
	if to == "now":
		chosen.erase(setting)
	else:
		chosen[setting] = to
	return true


## One setting, by name, at once. keep: also for the next time the game is opened. false = there is no such setting or choice.
static func set_one(setting: String, to: String, keep := true) -> bool:
	ready()
	var was := choice(setting)
	if not _note(setting, to):
		return false
	_changed([setting] if was != to else [], keep)
	return true


## A ready-made level: the looks only, the settings in `aside` stay.
static func set_level(l: String, keep := true) -> bool:
	ready()
	if not cfg.levels.has(l):
		return false
	var to: Dictionary = (cfg.levels[l].set as Dictionary).duplicate()
	for k in cfg.aside:
		if chosen.has(k):
			to[k] = chosen[k]
	_all(to, keep)
	return true


## The way out of any bad choice: everything as when the game was first opened.
static func back(keep := true) -> void:
	ready()
	_all({}, keep)


static func _all(to: Dictionary, keep: bool) -> void:
	var what := []
	for k in cfg.settings:
		if chosen.get(k, "now") != to.get(k, "now"):
			what.append(k)
	chosen = to
	_changed(what, keep)


static func _changed(what: Array, keep: bool) -> void:
	_sums()
	if "brush" in what:                                       # BRUSH1
		Brush.turn(choice("brush") == "now")
	if keep:
		var f := FileAccess.open(FILE, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(chosen, " "))
	if not what.is_empty():
		(Engine.get_main_loop() as SceneTree).call_group(&"graphics", &"graphics_changed", what)      # main.gd, and the page and counter


static func _sums() -> void:
	_walkers_sq = pow(float(numbers("small").walkers), 2.0)


# ---------------------------------------------------------------- setting it

## Everything the engine and the picture's own light need to know. what: only these settings (empty = all, when the game opens or is built again).
static func apply(vp: Viewport, env: Environment, sun: DirectionalLight3D = null, moon: DirectionalLight3D = null, sea: ShaderMaterial = null, what := []) -> void:
	if not can() or vp == null:
		return
	ready()
	var all := what.is_empty()
	if all or "size" in what:
		var s := float(numbers("size").scale)
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = s
	if all or "edges" in what:
		var E := numbers("edges")
		vp.msaa_3d = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X}.get(int(E.msaa), Viewport.MSAA_4X)
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if int(E.after) == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
		# V2 (25 Dec 2026): Godot makes the drawing programs of every thing ready before it is first seen, but for the smoothing written in the project's
		# settings, not for the one chosen here. While the two differed, each was made a second time in the middle of the first picture that needed
		# it: a stop, the first time the soft dark in corners went off, and at each new kind of thing.
		if int(ProjectSettings.get_setting(SAMPLES)) != vp.msaa_3d:
			ProjectSettings.set_setting(SAMPLES, vp.msaa_3d)          # (for this session only: nothing is written to the project)
	if all or "shadows" in what:
		var map := int(numbers("shadows").map)
		for l: DirectionalLight3D in [sun, moon]:
			if l != null:
				l.shadow_enabled = map > 0
		if map > 0 and map != int(_told.map):
			_told.map = map
			RenderingServer.directional_shadow_atlas_set_size(map, bool(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits")))
	if all or "soft" in what:
		var filter := int(numbers("soft").filter)
		if filter != int(_told.filter):
			_told.filter = filter
			RenderingServer.directional_soft_shadow_filter_set_quality(filter)
	if env != null:
		if all or "corners" in what:
			env.ssao_enabled = corners()
			preload("res://scripts/soft_foot.gd").corners(env.ssao_enabled)      # V10: without it the foot of the walls makes its own shade close by too
		if all or "glow" in what:
			env.glow_enabled = on("glow")
	if (all or "sea" in what) and sea != null:
		sea_look(sea)
	if all or "small" in what:
		vp.mesh_lod_threshold = float(numbers("small").shapes)
	if what.has("plants") or what.has("small"):
		for n in vp.get_tree().get_nodes_in_group(REACH):
			_reach(n)
	if all or "limit" in what:
		var most := int(numbers("limit").most)
		if most != int(_told.most):                               # (told only when it is another: a timing script's own choice stays)
			_told.most = most
			Engine.max_fps = most
	if all or "wait" in what:
		var w := on("wait")
		if w != bool(_told.wait):
			_told.wait = w
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if w else DisplayServer.VSYNC_DISABLED)


## Is the soft dark in corners drawn? (V2: main.gd _corner_shade puts it off from high up as well.)
static func corners() -> bool:
	return on("corners")


## The sea's own numbers are put aside on the material while others stand in their place, and come back untouched.
static func sea_look(m: ShaderMaterial) -> void:
	sea_back(m)
	var D := numbers("sea")
	if D.is_empty():
		return
	var own := {}
	for k in D:
		own[k] = m.get_shader_parameter(k)
		m.set_shader_parameter(k, Vector2(D[k][0], D[k][1]) if D[k] is Array else float(D[k]))
	m.set_meta(&"own_numbers", own)


## Before somebody else gives the sea its numbers anew (main.gd): its own first, then theirs, then sea_look() again.
static func sea_back(m: ShaderMaterial) -> void:
	if m.has_meta(&"own_numbers"):
		var own: Dictionary = m.get_meta(&"own_numbers")
		for k in own:
			m.set_shader_parameter(k, own[k])
		m.remove_meta(&"own_numbers")


## Draw this only up to so many metres, times what is chosen. kind: "trees", "plants" (setting plants), "small", "people" (setting small).
static func reach(n: GeometryInstance3D, kind: StringName, metres: float) -> void:
	n.set_meta(REACH, [kind, metres])
	n.add_to_group(REACH)
	_reach(n)


static func _reach(n: GeometryInstance3D) -> void:
	var r: Array = n.get_meta(REACH)
	n.visibility_range_end = float(r[1]) * float(numbers("plants" if r[0] in [&"trees", &"plants"] else "small")[r[0]])


## Is somebody on a lane too far off to be drawn? far_sq: metres from the camera, squared.
static func too_far(far_sq: float) -> bool:
	return _walkers_sq > 0.0 and far_sq > _walkers_sq


## Does the camera leave out loose things under a metre (SunReach.SMALL), this far from the spot it looks at?
static func no_props(dist: float) -> bool:
	var to := float(numbers("small").props)
	return to > 0.0 and dist > to
