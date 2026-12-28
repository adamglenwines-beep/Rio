extends RefCounted
## O15 C++ test: are the answers the same to the last bit? The sea: many spots, times, zooms; and how each boat lies. The cheap fixes: walk_y, ground, plots_of over many spots.
const QA := preload("res://tests/qa/qa.gd")
func bits(x: float) -> PackedByteArray:
	var b := PackedByteArray(); b.resize(8); b.encode_double(0, x); return b
func run(m) -> void:
	var f = m.field; var tree: SceneTree = m.get_tree()
	m.get_viewport().disable_3d = true; Growth.speed = "paused"
	for i in 60: await tree.process_frame
	while not f._steps.is_empty(): await tree.process_frame
	var s: Sea = m.valley_sea
	print("SAME library: ", SeaNative.ready(), "; waves ", s.waves.size(), " floats ", s.floats.size(), " isles ", Island.isles.size())
	var r := RandomNumberGenerator.new(); r.seed = 5
	var bad := 0; var n := 0
	var spots := []
	for g in s.floats: spots.append(Vector2(g.base.origin.x, g.base.origin.z))
	for k in 60000:
		var p := Vector2(r.randf_range(-1500, 1500), r.randf_range(-1500, 1500)) if k % 3 == 0 else (spots[r.randi() % spots.size()] as Vector2) + Vector2(r.randf_range(-20, 20), r.randf_range(-20, 20))
		if k % 600 == 0:
			s._zoom = pow(2.0, r.randi() % 4); s.position = Vector3(snappedf(p.x, 8.0), s.rest_y, snappedf(p.y, 8.0)); s._cam_xz = p + Vector2(r.randf_range(-300, 300), 40); s._cam_seen = true; s._n_polish = k % 1200 == 0
			SeaNative.on = true; s._n_frame = -1; s._own = null
			s._numbers_now()
		var t := r.randf_range(0, 20000) if k % 2 == 0 else -1.0
		var dr := k % 5 != 0
		var own = s._own
		s._n_frame = Engine.get_process_frames()
		var a: float = s.height_at(p, t, dr)
		s._own = null
		var b: float = s.height_at(p, t, dr)
		s._own = own
		n += 1
		if bits(a) != bits(b):
			bad += 1
			if bad < 5: print("SAME differs ", p, " ", t, " ", a, " ", b, " by ", a - b)
	print("SAME heights: %d asked, %d not the same" % [n, bad])
	# boats: the whole picture with either
	bad = 0; n = 0
	Growth.speed = "slow"
	for k in 200:
		await tree.process_frame
		var keep := s.floats.map(func(g): return g.get("rest", 0.0))
		var res := []
		for who in [true, false]:
			SeaNative.on = who; s._n_frame = -1
			for i in s.floats.size(): s.floats[i]["rest"] = keep[i]
			s._all_afloat(0.0)
			res.append(s.floats.map(func(g): return [g.node.transform, bits(g.roll), bits(g.pitch)]))
		for i in res[0].size():
			n += 1
			if var_to_bytes(res[0][i]) != var_to_bytes(res[1][i]): bad += 1
		SeaNative.on = true
	print("SAME boats: %d lay, %d not the same" % [n, bad])
	for w in 20:
		var c := []
		for on in [false, true]:
			SeaNative.on = on; s._n_frame = -1
			var t0 := Time.get_ticks_usec()
			for k in 30: s._all_afloat(0.0)
			c.append((Time.get_ticks_usec() - t0) / 30000.0)
		if w > 16: print("SAME all afloat ms: scripts %.2f, C++ %.2f" % c)
	# the cheap ones
	bad = 0; n = 0
	var ps := []
	for h in f.plots.houses:
		for k in 12: ps.append((h.c as Vector2) + Vector2(r.randf_range(-15, 15), r.randf_range(-15, 15)))
	for q in f.services:
		for k in 30: ps.append((q.at as Vector2) + Vector2(r.randf_range(-12, 12), r.randf_range(-12, 12)))
	var ans := []; var tm := []
	for on in [false, true, false, true]:
		Cheap.on = on
		await tree.process_frame
		f.quays().hold()
		var t0 := Time.get_ticks_usec()
		var o := PackedFloat64Array()
		for q in ps: o.append(f.walk_y(q))
		tm.append((Time.get_ticks_usec() - t0) / 1000.0)
		f.quays().hold(false)
		for q in ps: o.append(f.height(q.x, q.y))
		for tid in Towns.ids(): o.append_array(PackedFloat64Array(f.plots_of(tid)))
		ans.append(o.to_byte_array())
	print("SAME spots walked on: %d asked, the same: %s; ms %s" % [ps.size(), ans[0] == ans[1] and ans[2] == ans[3] and ans[0] == ans[2], tm])
	print("SAME END"); tree.quit()
