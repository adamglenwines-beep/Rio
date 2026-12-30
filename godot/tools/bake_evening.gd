extends SceneTree
## FEAST2 (30 Dec 2026): makes kit/people/evening.res from what tools/kit/people/new/evening.py wrote: how the man and the woman stand, turn, bend down and sit on the evening of lights on the water.
##   godot --headless --path godot -s res://tools/bake_evening.gd -- <folder>
## "keys": the postures' names in order; for each of man and woman "hand": where the right hand is in each, and for "frames" (in full) and "far" [places, turns, rows]: WIDE corners a row, `rows` rows a posture;
## turns: first the normals of a posture, then its tangents (shaders/evening_people.gdshader).

const WIDE := 128


func _initialize() -> void:
	var from := OS.get_cmdline_user_args()[0]
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(from + "/evening.json"))
	var out := {"keys": PackedStringArray(J["keys"])}
	for kind in ["man", "woman"]:
		var one := {"hand": PackedVector3Array(), "tall": float(J[kind].tall)}
		for p in J[kind].hand:
			one.hand.append(Vector3(p[0], p[1], p[2]))
		for level in ["frames", "far"]:
			var n := int(J[kind].counts[level])
			var rows := ceili(float(n) / WIDE)
			var many: int = out["keys"].size()
			var f := FileAccess.open("%s/evening_%s_%s.bin" % [from, kind, level], FileAccess.READ)
			var img := _picture(f, n, 16, rows, many, Image.FORMAT_RGBAF)
			img.convert(Image.FORMAT_RGBAH)
			one[level] = [img, _picture(f, n, 4, rows, many * 2, Image.FORMAT_RGBA8), rows]
			print("bake_evening: ", kind, " ", level, ": ", n, " corners, ", img.get_size())
		out[kind] = one
	var r := Resource.new()
	r.set_meta("evening", out)
	print("bake_evening: saved ", ResourceSaver.save(r, "res://kit/people/evening.res", ResourceSaver.FLAG_COMPRESS))
	quit()


func _picture(f: FileAccess, n: int, size: int, rows: int, many: int, form: int) -> Image:
	var all := PackedByteArray()
	for k in many:
		var b := f.get_buffer(n * size)
		b.resize(WIDE * rows * size)
		all.append_array(b)
	return Image.create_from_data(WIDE, rows * many, false, form, all)
