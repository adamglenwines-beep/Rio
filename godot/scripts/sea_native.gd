class_name SeaNative
extends RefCounted
## O15 (28 Dec 2026), A TRIAL: how high the sea is at a spot and how a boat lies on it, worked out in C++ (native/sea/, made by native/sea/build.sh into godot/bin/).
## sea.gd stays as it is and does the work wherever the library is missing or switched off (--nocpp, or `on` = false). This is all that crosses over: the waves, the shore map and the
## islands' places once, the clock and the camera once a picture, then a question for each boat.

const FILE := "res://bin/rio_sea.gdextension"
static var on := true
static var tried := false
static var there := false
var own: RefCounted                    # RioSea
var _knows := []


static func ready() -> bool:
	if not tried:
		tried = true
		if OS.get_cmdline_user_args().has("--nocpp"):
			on = false
		elif FileAccess.file_exists(FILE):
			there = ClassDB.class_exists("RioSea") or GDExtensionManager.load_extension(FILE) == GDExtensionManager.LOAD_STATUS_OK
	return on and there


## Once a picture (sea.gd _numbers_now): whatever changed is told.
func picture(s: Sea) -> RefCounted:
	if own == null:
		own = ClassDB.instantiate("RioSea")
	var m: Dictionary = Sea.cfg.get("mesh", {})
	var few := [s.rest_y, s.shore_min, s.calm_from, s.calm_to, 1.0 if Sea.bend_on else 0.0, Sea.bend_m, s.set_k, s.set_w, s.set_amount, s.set_from, float(m.get("cell", 1.0)), float(m.get("inner", 56.0)), float(m.get("grow", 1.07))]
	var knows := [few, s.waves, s.set_dir, s.shore_img, s.shore_rect, s.map_spot.is_valid()]
	if knows != _knows:
		_knows = [few, s.waves.duplicate(true), s.set_dir, s.shore_img, s.shore_rect, s.map_spot.is_valid()]
		var l := PackedFloat64Array()
		for w in s.waves:
			l.append_array([w[0].x, w[0].y, w[1], w[2], w[3], w[4], w[5], w[6]])
		own.set_waves(l, PackedFloat64Array(few), s.set_dir)
		if s.shore_img != null:
			var im: Image = s.shore_img.duplicate()
			im.clear_mipmaps()
			im.convert(Image.FORMAT_RF)
			own.set_shore(im.get_data().to_float32_array(), im.get_width(), im.get_height(), s.shore_rect)
		var isles := PackedFloat64Array()
		var mg := Island._margin(1)
		for i in range(1, Island.isles.size()):
			var I: Dictionary = Island.isles[i]
			isles.append_array([I.half + mg, I.at.x, I.at.y, I.shift[1].x, I.shift[1].y])
		own.set_isles(Island.half + mg, isles, s.map_spot.is_valid() and Island.isles.size() > 1)
	clock(s)
	return own


func clock(s: Sea) -> void:
	own.picture(Sea.now(), s._zoom, s.position, s._cam_xz, s._cam_seen, s._n_polish, s._n_far_from, s._n_far_to)
