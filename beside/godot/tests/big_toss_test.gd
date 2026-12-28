extends SceneTree
## 26 Dec 2026: the rope toss of a tartana and a leudo (scripts/big_toss.gd): one man, one rope, at the right place, at the right time.
## godot --headless --path godot -s tests/big_toss_test.gd

var _n := 0
var _bad := 0


func ok(good: bool, what: String) -> void:
	_n += 1
	if not good:
		_bad += 1
		print("FAIL ", what)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	PropKit.ready()
	Coin.ready()
	Trades.ready()
	Hoist.ready()
	HarbourMaster.ready()
	Berthing.ready()
	Boatyard.ready()
	HoistShow.all = true
	for id in ["leudo", "tartana"]:
		var edge: float = Mooring.size_of(id).y * 0.5 + float(HarbourMaster.cfg.big.off)
		for sd in [1.0, -1.0]:
			for z in [-3.0, -1.0, 0.0, 2.0, 3.0]:              # bollards stand every 6 m: the nearest is never farther along the edge than that
				await _one(id, Vector2(sd * (edge + 0.95), BigBoats.bitt(_boat(id), true, 0.0).z + z))
		ok(BigToss.place(id, Vector2(edge + 0.95, 14.0)).is_empty() and BigToss.place(id, Vector2(edge + 7.0, 5.0)).is_empty() and BigToss.place(id, Vector2(edge + 0.95, -5.0)).is_empty(), "%s: too far off is out of his reach" % id)
	print("Big toss: the rope moves at most %.2f m in a sixtieth of a second" % _most)
	print("Big toss tests: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad else 0)


var _most := 0.0
var _made := {}
func _boat(id: String) -> Node3D:
	if not _made.has(id):
		var w := Node3D.new()
		root.add_child(w)
		_made[id] = PropKit.add(w, id, Vector3.ZERO, 0.0, "Afloat")
	return _made[id]


func _one(id: String, at: Vector2) -> void:
	var b := _boat(id)
	var say := "%s, bollard at %s" % [id, at]
	var h := HoistShow.of(b, "bench")
	while not HoistShow._read():
		await process_frame
	var toss := BigToss.fit(b, {"yaw": 0.0, "at": Vector2.ZERO}, at, 1.2, StandardMaterial3D.new())
	ok(toss != null, say + ": in his reach")
	if toss == null:
		return
	b.set_meta(&"big_toss", toss)
	var line := Node3D.new()
	b.add_child(line)
	line.visible = false
	toss.rest_on(line, Transform3D.IDENTITY)
	var F := toss.stand.transform
	# he stands on her deck, inside the rail, and the hull is under him
	var tm: TriangleMesh = (BigBoats._hull[id].hull as ArrayMesh).generate_triangle_mesh()
	var foot := F * Vector3(0.0, float(TossShow.parts.floor), float(RopeToss.cfg.reach.stands))
	var hit := tm.intersect_ray(foot + Vector3(0.01, 1.0, 0.01), Vector3.DOWN)
	ok(not hit.is_empty() and absf((hit.position as Vector3).y - foot.y) < 0.06, "%s: his feet are on the deck: %s" % [say, hit.get("position")])
	var home: float = BigToss.numbers().home[id]
	var stone := toss.stone
	var was: Array = []
	var most := 0.0
	var both := 0.0
	var least := 9.0
	var fade_in := float(Berthing.cfg.fade["in"])                      # (each fade is as long as the crews' own, so the times come from the data)
	var nums: Dictionary = RopeToss.cfg.big
	var leaves := float(nums.leaves)
	var comes := float(nums.comes) + fade_in + 0.02
	var goes := float(nums.goes) - 0.02
	var back := float(nums.back) + fade_in + 0.02
	ok(comes < 3.05 and goes > 8.1, "%s: he is wholly there before he works with the rope, and until it lies on the bitt" % say)
	var say2 := ""
	var say3 := ""
	var c := 1.0
	while c < 11.0:
		var left := home - c
		line.visible = left <= 0.0
		toss.go(left, 1.0, Transform3D.IDENTITY, Vector3(0, 5, 0))
		var works: bool = toss.man != null and toss.man.visible
		var much: float = toss.man.get_instance_shader_parameter(&"seen") if works else 0.0
		both = maxf(both, much + toss.away)
		if c > comes and c < goes:
			ok(much == 1.0 and toss.away == 0.0, "%s: at %.2f he is at the bow and not at his post" % [say, c])
		if c < leaves or c > back:
			ok(much == 0.0 and toss.away == 1.0, "%s: at %.2f he is at his post" % [say, c])
		var ropes := int(toss.rope != null and toss.rope.visible) + int(toss.lies.is_visible_in_tree())
		ok(ropes == (1 if c >= BigToss._has_it() else 0), "%s: at %.2f there are %d ropes ashore" % [say, c, ropes])
		ok(int(toss.coil.visible) + ropes == 1, "%s: at %.2f there is one coil" % [say, c])
		if c >= BigToss._has_it() and c <= 9.45:
			var S := toss.strands(c, F.affine_inverse(), true)
			var p: PackedVector3Array = S[-2][0]
			var even := _even(p)
			if not was.is_empty():
				for i in even.size():
					var step := _from(was, even[i])               # (how far it is from anywhere the rope was a moment ago: that a point slips along it is no jump)
					if step > most:
						most = step
						say3 = " at %.2f s, %d tenths along" % [c, i]
			was = Array(p)
			if c > 5.7:                                        # tight, the rope runs over the rail, not through the planks
				for i in even.size():
					var q: Vector3 = F * (even[i] as Vector3)
					var r := BigToss.rail(id, signf(at.x), Vector2(foot.x, foot.z), Vector2(q.x, q.z))
					if r != Vector3.INF and Vector2(r.x, r.z).distance_to(Vector2(q.x, q.z)) < 0.25 and absf(q.x) > absf(r.x) - 0.06:
						if q.y - r.y < least:
							say2 = " at %.2f s, %d tenths along" % [c, i]
						least = minf(least, q.y - r.y)
		c += 1.0 / 60.0
	_most = maxf(_most, most)
	ok(both <= 1.0001, "%s: he is never in two places: %.2f" % [say, both])
	ok(most < 0.2, "%s: the rope does not jump: %.2f m in a sixtieth of a second%s" % [say, most, say3])
	ok(least > -0.03, "%s: the rope goes over the rail: %.2f m%s" % [say, least, say2])
	var E := toss.strands(9.45, F.affine_inverse(), true)
	var knot: Vector3 = F * (E[-2][0] as PackedVector3Array)[-1]
	ok(Vector2(knot.x - stone.x, knot.z - stone.z).length() < 0.2, "%s: it lies round the bollard" % say)
	ok(E[-2][0].size() > 0 and _off(E[-2][0], F.affine_inverse() * BigBoats.bitt(b, true, at.x)) < 0.12, "%s: and is made fast to her own bitt" % say)
	# a pause: the same second, the same picture; a fast game: nobody tosses, she is simply tied up
	toss.go(home - 4.0, 0.01, Transform3D.IDENTITY, Vector3.ZERO)
	ok(toss.man.visible, "%s: a pause changes nothing" % say)
	toss.go(INF, 1.0, Transform3D.IDENTITY, Vector3.ZERO)
	toss.go(home - 3.0, 5.0, Transform3D.IDENTITY, Vector3.ZERO)
	ok(not toss.man.visible and toss.away == 1.0 and toss.lies.visible, "%s: in a fast game he does not" % say)
	b.remove_meta(&"big_toss")
	toss.free_nodes()
	line.queue_free()
	await process_frame


func _from(l: Array, p: Vector3) -> float:
	var d := INF
	for i in l.size() - 1:
		d = minf(d, Geometry3D.get_closest_point_to_segment(p, l[i], l[i + 1]).distance_to(p))
	return d


func _off(l: PackedVector3Array, p: Vector3) -> float:
	var d := INF
	for q in l:
		d = minf(d, q.distance_to(p))
	return d


func _even(l: PackedVector3Array) -> Array:
	var all := 0.0
	for i in l.size() - 1:
		all += l[i].distance_to(l[i + 1])
	var out := []
	var i := 0
	var at := 0.0
	for k in 11:
		var want := all * k / 10.0
		while i < l.size() - 2 and at + l[i].distance_to(l[i + 1]) < want:
			at += l[i].distance_to(l[i + 1])
			i += 1
		out.append(l[i].lerp(l[i + 1], clampf((want - at) / maxf(0.00001, l[i].distance_to(l[i + 1])), 0.0, 1.0)))
	return out
