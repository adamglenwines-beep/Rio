class_name ShoreWaves
extends RefCounted
## V14 (26 Dec 2026), a living shore: hands the picture of the waves near land (tools/sea/shore_waves.py: when a crest passes, how much of the swell comes in)
## to the sea, the ground and the rocks, and lays the calm behind breakwalls and quays built in play over it, on a thread, so that nothing stands still.
## Looks only: no rule, boat or depth reads any of it. Numbers: data/water.json -> live. Test tools "Sea: waves run up the shore"; --oldshore.

static var _base: Image              # the picture as made for the bare islands (half floats: seconds, share), laid out like the shore map
static var _tex: ImageTexture
static var _rect := Vector4.ZERO
static var _sig := 0                 # which walls the picture on the screen has in it
static var _task := -1
static var _done: Image


static func on() -> bool:
	return StoneRun.on("sea_shore") and SeaMend.lace()


## A new scene, or a new game: begin again.
static func fresh() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_done = null
	_sig = 0
	_base = null
	_tex = null


## Put the islands' pictures side by side, as main.gd _depth_bake() does with their depths, and tell every shader where they lie.
static func start(rect: Vector4, live: Dictionary) -> void:
	fresh()
	_rect = rect
	var w := int(round(1.0 / rect.z))
	var h := int(round(1.0 / rect.w))
	_base = Image.create(w, h, false, Image.FORMAT_RGH)
	_base.fill(Color(0.0, 1.0, 0.0))
	var mg := float(Island.sea.get("shore_margin", 32.0))
	var lo := Vector2(rect.x, rect.y)
	var where := Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO)
	var wide := Vector4(Island.half + mg, 0, 0, 0)
	for i in Island.isles.size():
		var isl: Dictionary = Island.isles[i]
		var hw := float(isl.half) + mg
		var side := int(round(2.0 * hw))
		var shift: Vector2 = isl.shift[1] if Island.isles.size() > 1 else Vector2.ZERO
		if i in [1, 2, 3]:
			where[i - 1] = Vector4((isl.at as Vector2).x, (isl.at as Vector2).y, shift.x, shift.y)
			wide[i] = hw
		var path := "res://data/islands/%s_waves.bin" % str(isl.name)
		if not FileAccess.file_exists(path):
			continue
		var raw := FileAccess.get_file_as_bytes(path).decompress(side * side * 4, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() != side * side * 4:
			push_warning("%s does not fit its island: run tools/sea/shore_waves.py again" % path)
			continue
		var at: Vector2 = (isl.at as Vector2) - Vector2(hw, hw) + shift - lo
		_base.blit_rect(Image.create_from_data(side, side, false, Image.FORMAT_RGH, raw), Rect2i(0, 0, side, side), Vector2i(at.round()))
	_tex = ImageTexture.create_from_image(_base)
	var R := RenderingServer
	R.global_shader_parameter_set("shore_waves", _tex)
	R.global_shader_parameter_set("shore_waves_at", rect)
	R.global_shader_parameter_set("shore_isles", where)
	R.global_shader_parameter_set("shore_half", wide)
	numbers(live)


## The land's numbers (the sea's own go to its material: SeaMend.numbers).
static func numbers(live: Dictionary) -> void:
	var L: Dictionary = live.get("land", {})
	for k in ["run", "sheet"]:
		if L.has(k):
			RenderingServer.global_shader_parameter_set("shore_" + k, Vector4(L[k][0], L[k][1], L[k][2], L[k][3]))
	RenderingServer.global_shader_parameter_set("shore_damp", float(L.get("damp", 0.45)))
	var c: Array = L.get("colour", [0.5, 0.66, 0.62])
	RenderingServer.global_shader_parameter_set("shore_sheet_col", Color(c[0], c[1], c[2]))


## Each frame: the sea's clock, for the land too. sea: the island's sea, whose first wave gives the beat.
static func tick(sea: Sea, live: Dictionary) -> void:
	if _tex == null or sea.waves.is_empty():
		return
	RenderingServer.global_shader_parameter_set("shore_beat", Vector4(Sea.now(), TAU / float(sea.waves[0][4]), 1.0 if on() else 0.0, float(live.get("uneven", 0.3))))
