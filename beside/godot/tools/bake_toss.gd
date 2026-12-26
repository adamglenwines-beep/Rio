extends "res://tools/bake_net.gd"
## T5 (28 Dec 2026): makes kit/props/gozzo/toss.res (the man of a fishing gozzo who tosses his rope on to a bollard) from toss.bin of tools/kit/props/gozzo_new/toss/pack_toss.py:
##   godot --headless --path godot -s res://tools/bake_toss.gd -- --from=/tmp/.../bake/toss.bin
## "mesh", "places" and "turns" as in haul.res; "count" moments over "seconds"; hands, axes, opens = both fists (left, right) at each moment, the way a rope runs through them, how far open;
## "middle" = where he stands (x, z); "marks" = the seconds of the movement (up, over, take, ready, back1 .. end); coil, post, lead = places in the boat.


func _initialize() -> void:
	var H := {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			H = _open(a.trim_prefix("--from="))
	var mesh := _man(H.man_mesh)
	mesh.custom_aabb = AABB(Vector3(-2, -1, -2), Vector3(4, 4, 6))
	var v3 := func(l: Array) -> PackedVector3Array:
		var o := PackedVector3Array()
		for i in range(0, l.size(), 3):
			o.append(Vector3(l[i], l[i + 1], l[i + 2]))
		return o
	var mid := PackedVector2Array()
	for i in range(0, H.middle.size(), 2):
		mid.append(Vector2(H.middle[i], H.middle[i + 1]))
	var out := {"mesh": mesh, "places": _texture(H.man, Image.FORMAT_RGBAH), "turns": _texture(H.man_n, Image.FORMAT_RGBA8), "points": int(H.man.n), "count": int(H.count), "seconds": float(H.seconds),
		"hands": v3.call(H.hands), "axes": v3.call(H.axes), "opens": PackedFloat32Array(H.opens), "middle": mid, "marks": H.marks, "coil": v3.call(H.coil)[0], "post": v3.call(H.post)[0], "lead": v3.call(H.lead)[0], "floor": float(H.floor)}
	var res := Resource.new()
	res.set_meta("toss", out)
	print("saved ", ResourceSaver.save(res, "res://kit/props/gozzo/toss.res", ResourceSaver.FLAG_COMPRESS))
	quit()
