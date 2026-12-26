class_name SeaBeds
extends RefCounted
## V12b (26 Dec 2026): the sea floor at Cala: dark beds of stone with a lane of pale sand, the stones' shadows, and a real net of sunlight that wanders over it
## (data/sea_beds.json; tools/sea/cala_beds.py and caustics.py make the pictures; Test tools "Sea floor at Cala: dark beds"; --oldfloor). Off = the floor of
## tools/sea/cala_floor.py. Drawing only: no depth, berth or boat's way is read from here.

static var cfg := {}
static var _nets: Texture2DArray


## With the old sea (V12 off, --oldsea) the old floor lies under it too, as it was then.
static func on() -> bool:
	return StoneRun.on("sea_beds") and StoneRun.on("sea_mend")


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea_beds.json"))


## The pictures and numbers for the sea's material; called when it is made and at the press of the switch.
static func numbers(m: ShaderMaterial, water: Dictionary) -> void:
	ready()
	var name := "cala_beds" if on() else "cala_floor"
	if not FileAccess.file_exists("res://kit/sea/%s.json" % name):
		return
	var cf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://kit/sea/%s.json" % name))
	m.set_shader_parameter("sea2_col", load("res://kit/sea/%s_c.png" % name))
	m.set_shader_parameter("sea2_hgt", load("res://kit/sea/%s_h.png" % name))
	m.set_shader_parameter("sea2_rect", Vector4(cf.rect[0], cf.rect[1], cf.rect[2], cf.rect[3]))
	m.set_shader_parameter("sea2_hmax", float(cf.hmax))
	for key in ["bright", "sun", "keep"]:
		m.set_shader_parameter("sea2_" + key, float(water.get("sea2", {}).get(key, 1.0)))
	if not on():
		return
	m.set_shader_parameter("beds_light", load("res://kit/sea/cala_beds_s.png"))
	m.set_shader_parameter("net_stack", nets())
	m.set_shader_parameter("net_tile", float(cfg.nets.tile))
	m.set_shader_parameter("net_steps", float(cfg.nets.steps))
	m.set_shader_parameter("net_most", float(cfg.nets.most))
	for key in cfg.look:
		var v = cfg.look[key]
		if not str(key).begins_with("_"):
			m.set_shader_parameter(key, (Vector3(v[0], v[1], v[2]) if v.size() == 3 else Vector2(v[0], v[1])) if v is Array else float(v))


## The nets of light, one moment on top of the other, each with its smaller copies for far off.
static func nets() -> Texture2DArray:
	if _nets == null:
		ready()
		var sheet: Image = (load("res://kit/sea/sea_net.png") as Texture2D).get_image()
		if sheet.is_compressed():
			sheet.decompress()
		sheet.convert(Image.FORMAT_L8)
		var side := sheet.get_width()
		var all: Array[Image] = []
		for i in int(cfg.nets.steps):
			var one := sheet.get_region(Rect2i(0, i * side, side, side))
			one.generate_mipmaps()
			all.append(one)
		_nets = Texture2DArray.new()
		_nets.create_from_images(all)
	return _nets
