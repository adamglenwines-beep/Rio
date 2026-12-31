class_name SeaMirror
extends Node3D
## MIRROR1 (30 Dec 2026): calm water near land mirrors houses, boats, piers and lit windows. A thin sheet over the sea, in squares, only where there is water near land
## (shaders/sea_mirror.gdshader: how it is done). It is there only while the camera looks low over the water: from Adam's usual height it is hidden, and then Godot does not
## even copy the picture for it. Drawing only: no rule knows of it. Numbers: data/sea_mirror.json. Menu, Graphics, "Mirror on the water"; start word --graphics=mirror:off.

const FILE := "res://data/sea_mirror.json"
static var cfg := {}

var mat: ShaderMaterial
var _wave_no := 0
var sea_mat: ShaderMaterial              # the sea's own material: ripples, sky and maps are read from it
var tiles: Array[MeshInstance3D] = []
var whole := -1.0                       # how much of it is there just now (0 to 1)
var _own: PackedStringArray = []        # what the sheet's shader shares with the sea's, by name
var _warm := 3                          # painted, unseen, in the first pictures of the game: the graphics card makes its program then, not when the view is first laid low


static func numbers() -> Dictionary:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return cfg


## How much of the mirror there is for a camera that looks down by so many degrees.
static func share(down: float) -> float:
	var T: Array = numbers().tilt
	return 1.0 - smoothstep(float(T[0]), float(T[1]), down)


## The squares (their middles, metres) that hold water near land. shore: metres to the nearest land; heights: the ground (under 0 = the sea's floor); both laid out as rect says.
static func squares(isles: Array, shore: Image, heights: Image, rect: Vector4, to_map: Callable, wide: float, land: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var w := shore.get_width()
	var h := shore.get_height()
	const LOOKS := 8
	for isl in isles:
		var at: Vector2 = isl.at
		var n := int(ceil((float(isl.half) + 32.0) / wide))
		for iz in range(-n, n):
			for ix in range(-n, n):
				var lo := at + Vector2(ix, iz) * wide
				var found := false
				for k in LOOKS * LOOKS:
					var p: Vector2 = to_map.call(lo + Vector2(k % LOOKS + 0.5, k / LOOKS + 0.5) * wide / LOOKS)
					if is_inf(p.x):
						continue
					var x := int((p.x - rect.x) * rect.z * w)
					var y := int((p.y - rect.y) * rect.w * h)
					if x >= 0 and y >= 0 and x < w and y < h and heights.get_pixel(x, y).r < 0.0 and shore.get_pixel(x, y).r < land:
						found = true
						break
				if found:
					out.append(lo + Vector2(wide, wide) * 0.5)
	return out


func setup(water: ShaderMaterial, spots: PackedVector2Array) -> void:
	numbers()
	name = "SeaMirror"
	process_priority = 2                                          # after the camera and the sea
	sea_mat = water
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/sea_mirror.gdshader")
	for key in cfg:
		var v = cfg[key]
		if str(key).ends_with("about") or key in ["tilt", "tile"]:
			continue
		mat.set_shader_parameter("mir_" + key, Vector2(v[0], v[1]) if v is Array else float(v))
	for u in mat.shader.get_shader_uniform_list():
		if not str(u.name).begins_with("mir_") and not str(u.name) in ["picture", "far_off"]:
			_own.append(str(u.name))
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * float(cfg.tile)
	for p in spots:
		var t := MeshInstance3D.new()
		t.mesh = q
		t.material_override = mat
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		t.layers = preload("res://scripts/book_art.gd").MARK                                  # only the player's own camera: not the town's window or the small views
		t.position = Vector3(p.x, 0.0, p.y)
		t.sorting_offset = -200000.0                              # the first of all that is see-through: smoke, nets, ropes and the clouds' shadows come over it
		t.visibility_range_end = float(cfg.reach[1]) + float(cfg.tile)
		add_child(t)
		tiles.append(t)
	if not tiles.is_empty():
		tiles[0].extra_cull_margin = 16000.0
		tiles[0].visibility_range_end = 0.0
	take()


## The sea's own numbers and maps.
func take() -> void:
	for n in _own:
		mat.set_shader_parameter(n, sea_mat.get_shader_parameter(n))


func _process(_delta: float) -> void:
	if _warm > 0:
		_warm -= 1
		mat.set_shader_parameter("mir_whole", 0.0)
		if _warm == 0 and not tiles.is_empty():
			tiles[0].extra_cull_margin = 0.0
			tiles[0].visibility_range_end = float(cfg.reach[1]) + float(cfg.tile)
		return
	var cam := get_viewport().get_camera_3d()
	var now := 0.0
	if cam != null and Quality.on("mirror") and cam.global_position.y > 0.0:
		now = share(rad_to_deg(asin(clampf(cam.global_transform.basis.z.y, -1.0, 1.0))))
	if now != whole:
		if now > 0.0 and whole <= 0.0:
			take()
		whole = now
		visible = whole > 0.0
		mat.set_shader_parameter("mir_whole", whole)
	if visible:
		mat.set_shader_parameter("roll_time", Sea.now())
		if _wave_no != Sea.wave_no:                             # ROUGH1: the waves are higher or lower than they were
			_wave_no = Sea.wave_no
			for n in ["roll_a", "roll_b", "roll_total", "open_caps"]:
				mat.set_shader_parameter(n, sea_mat.get_shader_parameter(n))
		mat.set_shader_parameter("sky_clear", sea_mat.get_shader_parameter("sky_clear"))
		for n in ["fog_on", "fog_now", "fog_was", "fog_rect", "fog_open"]:                          # FOG1: the cover opens while one looks
			mat.set_shader_parameter(n, sea_mat.get_shader_parameter(n))
		var sun = sea_mat.get_shader_parameter("sea3_sun")
		var lit := 1.0 if sun == null else maxf(sun.x, maxf(sun.y, sun.z))
		mat.set_shader_parameter("mir_dark", 1.0 - smoothstep(0.0, 0.25, lit))
