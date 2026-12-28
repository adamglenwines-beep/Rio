class_name Quality
extends RefCounted
## v1.273: how finely the PC version draws the picture (data/quality.json). The choice is the player's, not the
## saved game's, so it is kept on its own (user://picture.json). Forward+ only: the browser version is left alone.

const FILE := "user://picture.json"
const SAMPLES := "rendering/anti_aliasing/quality/msaa_3d"
static var cfg := {}
static var level := ""


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/quality.json"))
	level = str(cfg.start)
	if FileAccess.file_exists(FILE):
		var kept = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if kept is Dictionary and cfg.levels.has(str(kept.get("level", ""))):
			level = str(kept.level)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality=") and cfg.levels.has(a.trim_prefix("--quality=")):
			level = a.trim_prefix("--quality=")


static func can() -> bool:
	return str(RenderingServer.get_current_rendering_method()) == "forward_plus"


## The next level; kept for the next time the game is opened.
static func next() -> void:
	ready()
	var all: Array = cfg.levels.keys()
	level = all[(all.find(level) + 1) % all.size()]
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"level": level}))


static func name() -> String:
	ready()
	return str(cfg.levels[level].name)


static func apply(vp: Viewport, env: Environment) -> void:
	if not can() or vp == null:
		return
	ready()
	var L: Dictionary = cfg.levels[level]
	var s := float(L.scale)
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if s < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = s
	vp.msaa_3d = {0: Viewport.MSAA_DISABLED, 2: Viewport.MSAA_2X}.get(int(L.msaa), Viewport.MSAA_4X)
	# V2 (25 Dec 2026): Godot makes the drawing programs of every thing ready before it is first seen, but for the smoothing written in the project's
	# settings, not for the one chosen here. While the two differed, each was made a second time in the middle of the first picture that needed
	# it: a stop, the first time the soft dark in corners went off, and at each new kind of thing.
	if int(ProjectSettings.get_setting(SAMPLES)) != vp.msaa_3d:
		ProjectSettings.set_setting(SAMPLES, vp.msaa_3d)              # (for this session only: nothing is written to the project)
	if env != null:
		env.ssao_enabled = corners()
		preload("res://scripts/soft_foot.gd").corners(env.ssao_enabled)      # V10: without it the foot of the walls makes its own shade close by too


## Is the soft dark in corners drawn at this level? (V2: main.gd _corner_shade puts it off from high up as well.)
static func corners() -> bool:
	if not can():
		return true
	ready()
	return bool(cfg.levels[level].contact_shade)
