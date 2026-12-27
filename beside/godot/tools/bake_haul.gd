extends "res://tools/bake_net.gd"
## P2 (26 Dec 2026): makes kit/props/gozzo/haul.res (the man and the child who pull their gozzo up the beach) from haul_man.bin and haul_boy.bin of tools/kit/props/gozzo_new/haul/pack.py:
##   godot --headless --path godot -s res://tools/bake_haul.gd -- --from=/tmp/.../bake/
## For each of the two: "mesh" (every corner knows the number of its point), "places" and "turns" (where each point is at every kept moment, shaders/moments.gdshaderinc),
## "points", and "clips": row = its first moment, count, seconds, where / low (his middle and his lowest point at each moment), hands (left and right fist).


func _initialize() -> void:
	var from := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			from = a.trim_prefix("--from=")
	var out := {}
	for who in ["man", "boy"]:
		var H := _open(from + "haul_" + who + ".bin")
		var clips := {}
		for n: String in H.clips:
			var c: Dictionary = H.clips[n]
			var where := PackedVector2Array()
			for i in range(0, c.where.size(), 2):
				where.append(Vector2(c.where[i], c.where[i + 1]))
			var hands := PackedVector3Array()
			for i in range(0, c.hands.size(), 3):
				hands.append(Vector3(c.hands[i], c.hands[i + 1], c.hands[i + 2]))
			clips[n] = {"row": int(c.row), "count": int(c.count), "seconds": float(c.seconds), "starts": float(c.starts), "where": where, "low": PackedFloat32Array(c.low), "hands": hands}
		var mesh := _man(H.man_mesh)
		mesh.custom_aabb = AABB(Vector3(-3, -3, -9), Vector3(6, 6, 18))
		out[who] = {"mesh": mesh, "places": _texture(H.man, Image.FORMAT_RGBAH), "turns": _texture(H.man_n, Image.FORMAT_RGBA8), "points": int(H.man.n), "clips": clips, "stride": float(H.stride)}
		out["slope"] = float(H.slope)
		out["ring"] = Vector3(H.ring[0], H.ring[1], H.ring[2])
		out["made_for"] = {"over": float(H.over), "hold": float(H.hold), "heave": float(H.heave)}
	var res := Resource.new()
	res.set_meta("haul", out)
	print("saved ", ResourceSaver.save(res, "res://kit/props/gozzo/haul.res", ResourceSaver.FLAG_COMPRESS))
	quit()
