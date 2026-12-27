extends SceneTree
## O3 (28 Dec 2026): writes the man as he was drawn before (his finished points, from the old gozzo.res, net.res and haul.res) into a folder, for tools/kit/people/legs/more.py. Run it in a checkout that still
## has them (git worktree add OLD 2f80d6e5):  godot --headless --path OLD/godot -s $PWD/tools/kit/people/legs/raw.gd -- --to=FOLDER/
var to: String = OS.get_cmdline_user_args()[0].trim_prefix("--to=")
func put(n: String, b: PackedByteArray) -> void:
	var f := FileAccess.open(to + n, FileAccess.WRITE)
	f.store_buffer(b)
func mesh(n: String, m: ArrayMesh, s: int) -> void:
	var A := m.surface_get_arrays(s)
	put(n + ".v", A[0].to_byte_array()); put(n + ".n", A[1].to_byte_array()); put(n + ".uv", A[4].to_byte_array()); put(n + ".uv2", A[5].to_byte_array()); put(n + ".i", A[12].to_byte_array())
func _initialize() -> void:
	var J := {}
	var G: Dictionary = load("res://kit/props/gozzo/gozzo.res").get_meta("gozzo")
	J.row = {"at": Array(G.at), "rest": G.rest, "n": G.rower.size()}
	for i in G.rower.size(): mesh("row%d" % i, G.rower[i], 0)
	mesh("sit", G.sit, 0)
	var N: Dictionary = load("res://kit/props/gozzo/net.res").get_meta("net")
	mesh("net", N.man, 0)
	put("net.places", N.places.get_image().get_data()); put("net.turns", N.turns.get_image().get_data())
	J.net = {"n": N.man_points, "at": Array(N.at), "parts": Array(N.parts), "times": N.times}
	var H: Dictionary = load("res://kit/props/gozzo/haul.res").get_meta("haul")
	mesh("haul", H.man.mesh, 0)
	put("haul.places", H.man.places.get_image().get_data()); put("haul.turns", H.man.turns.get_image().get_data())
	var C := {}
	for k in H.man.clips:
		var c: Dictionary = H.man.clips[k]
		C[k] = {"row": c.row, "count": c.count, "seconds": c.seconds, "starts": c.starts, "low": Array(c.low), "hands": Array(c.hands).map(func(v): return [v.x, v.y, v.z])}
	J.haul = {"n": H.man.points, "clips": C, "slope": H.slope, "made_for": H.made_for, "stride": H.man.stride, "size": [H.man.places.get_width(), H.man.places.get_height()]}
	put("all.json", JSON.stringify(J, "", false).to_utf8_buffer())
	quit()
