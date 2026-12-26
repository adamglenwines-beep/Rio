class_name SeaBeds
extends RefCounted
## V12b (26 Dec 2026): the sea floor at Cala: dark beds of stone with a lane of pale sand, the stones' shadows, and a real net of sunlight that runs over it (KA10: the way the waves go)
## (data/sea_beds.json; tools/sea/cala_beds.py and caustics.py make the pictures; Test tools "Sea floor at Cala: dark beds"; --oldfloor). Off = the floor of
## tools/sea/cala_floor.py. Drawing only: no depth, berth or boat's way is read from here.

static var cfg := {}
static var _nets: Texture2DArray


## With the old sea (V12 off, --oldsea) the old floor lies under it too, as it was then.
static func on() -> bool:
	return StoneRun.on("sea_beds") and StoneRun.on("sea_mend")


## V13: beds and lanes along all the other shores too. They are lit and shaded with Cala's numbers, so without its floor they are off as well.
static func isles() -> bool:
	return StoneRun.on("sea_isles") and on()


## Y4 (26 Dec 2026): a floor with depth: soft, pale and blue far down, the beds broken up, nets of light of two sizes in patches. It is worked out from the floors
## above, so without Cala's beds it is off as well.
static func deep() -> bool:
	return StoneRun.on("sea_depth") and on()


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea_beds.json"))


## The pictures and numbers for the sea's material; called when it is made and at the press of the switch.
static func numbers(m: ShaderMaterial, water: Dictionary) -> void:
	ready()
	var name := ("cala_deep" if deep() else "cala_beds") if on() else "cala_floor"
	if not FileAccess.file_exists("res://kit/sea/%s.json" % name):
		return
	var cf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://kit/sea/%s.json" % name))
	m.set_shader_parameter("sea2_col", load("res://kit/sea/%s_c.png" % name))
	m.set_shader_parameter("sea2_hgt", load("res://kit/sea/%s_h.png" % name))
	m.set_shader_parameter("sea2_rect", Vector4(cf.rect[0], cf.rect[1], cf.rect[2], cf.rect[3]))
	m.set_shader_parameter("sea2_hmax", float(cf.hmax))
	for key in ["bright", "sun", "keep"]:
		m.set_shader_parameter("sea2_" + key, float(water.get("sea2", {}).get(key, 1.0)))
	if isles():
		for key in cfg.isles.look:
			if not str(key).begins_with("_"):
				var n = cfg.isles.look[key]
				m.set_shader_parameter(key, Vector2(n[0], n[1]) if n is Array else float(n))
		m.set_shader_parameter("isle_tile", float(cfg.isles.tile.metres))
		m.set_shader_parameter("isle_hmax", float(cfg.isles.tile.hmax))
		m.set_shader_parameter("isle_buried", float(cfg.isles.plan.buried))
		m.set_shader_parameter("isle_col", load("res://kit/sea/isle_stones_c.png"))
		m.set_shader_parameter("isle_light", load("res://kit/sea/isle_stones_s.png"))
	if not on():
		return
	m.set_shader_parameter("beds_light", load("res://kit/sea/%s_s.png" % name))
	m.set_shader_parameter("net_stack", nets())
	m.set_shader_parameter("net_tile", float(cfg.nets.tile))
	m.set_shader_parameter("net_steps", float(cfg.nets.steps))
	m.set_shader_parameter("net_most", float(cfg.nets.most))
	m.set_shader_parameter("y4_cala", Vector3(cfg.cala.sand[0], cfg.cala.sand[1], cfg.cala.sand[2]))
	for block in [cfg.look, cfg.depth]:                          # (depth: Y4)
		for key in block:
			var v = block[key]
			if str(key).begins_with("_"):
				continue
			if not v is Array:
				m.set_shader_parameter(key, float(v))
			elif v.size() == 4:
				m.set_shader_parameter(key, Vector4(v[0], v[1], v[2], v[3]))
			else:
				m.set_shader_parameter(key, Vector3(v[0], v[1], v[2]) if v.size() == 3 else Vector2(v[0], v[1]))


## V13: the plans of all islands (data/islands/<name>_beds.bin, tools/sea/isle_beds.py: a square a metre, how deep the stony floor lies under sand and how much weed
## there is) side by side, laid out as the depth map is (main.gd, _depth_bake); w and h: its size. An island without a plan (a stand-in) has plain sand.
static func plans(w: int, h: int) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RG8)
	img.fill(Color8(200, 0, 0))
	var mg := float(Island.sea.get("shore_margin", 32.0))
	var lo := Vector2(-(Island.half + mg), -(Island.half + mg))
	for isl: Dictionary in Island.isles:
		var hw: float = float(isl.half) + mg
		var side := int(round(2.0 * hw))
		var path := "res://data/islands/%s_beds.bin" % str(isl.name)
		if not FileAccess.file_exists(path):
			continue
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.size() != side * side * 2:
			push_warning("%s is %d bytes; a plan of %d x %d was wanted (shore_margin changed? run tools/sea/isle_beds.py again)" % [path, bytes.size(), side, side])
			continue
		var to: Vector2 = (isl.at as Vector2) - Vector2(hw, hw) - lo + ((isl.shift[1] as Vector2) if Island.isles.size() > 1 else Vector2.ZERO)
		img.blit_rect(Image.create_from_data(side, side, false, Image.FORMAT_RG8, bytes), Rect2i(0, 0, side, side), Vector2i(int(round(to.x)), int(round(to.y))))
	return ImageTexture.create_from_image(img)


## KA10 (26 Dec 2026): which way the net of light runs, all islands side by side as above (data/islands/<name>_lace.bin, tools/sea/lace_ways.py: a square every few metres,
## metres a second to the east and south, 0 to 255 = -1 to 1).
static func ways(w: int, h: int) -> ImageTexture:
	ready()
	var cell := int(cfg.ways.cell)
	var img := Image.create(maxi(w / cell, 1), maxi(h / cell, 1), false, Image.FORMAT_RG8)
	img.fill(Color8(128, 32, 0))                                  # (open sea, where no floor is seen: north, as the swell)
	var mg := float(Island.sea.get("shore_margin", 32.0))
	var lo := Vector2(-(Island.half + mg), -(Island.half + mg))
	for isl: Dictionary in Island.isles:
		var hw: float = float(isl.half) + mg
		var side := int(round(2.0 * hw)) / cell
		var path := "res://data/islands/%s_lace.bin" % str(isl.name)
		if not FileAccess.file_exists(path):
			continue
		var bytes := FileAccess.get_file_as_bytes(path)
		if bytes.size() != side * side * 2:
			push_warning("%s does not fit its island: run tools/sea/lace_ways.py again" % path)
			continue
		var to: Vector2 = (isl.at as Vector2) - Vector2(hw, hw) - lo + ((isl.shift[1] as Vector2) if Island.isles.size() > 1 else Vector2.ZERO)
		img.blit_rect(Image.create_from_data(side, side, false, Image.FORMAT_RG8, bytes), Rect2i(0, 0, side, side), Vector2i((to / cell).round()))
	return ImageTexture.create_from_image(img)


## The nets of light, one moment on top of the other, each with its smaller copies for far off. Red: that moment, green: the next.
static func nets() -> Texture2DArray:
	if _nets == null:
		ready()
		var sheet: Image = (load("res://kit/sea/sea_net.png") as Texture2D).get_image()
		if sheet.is_compressed():
			sheet.decompress()
		sheet.convert(Image.FORMAT_RG8)
		var side := int(cfg.nets.dots)
		var across := int(cfg.nets.across)
		var all: Array[Image] = []
		for i in int(cfg.nets.steps):
			var one := sheet.get_region(Rect2i(i % across * side, i / across * side, side, side))
			one.generate_mipmaps()
			all.append(one)
		_nets = Texture2DArray.new()
		_nets.create_from_images(all)
	return _nets
