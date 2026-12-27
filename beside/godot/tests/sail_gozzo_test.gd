extends SceneTree
## Tests for the new sailing gozzo (T4: scripts/sail_gozzo.gd, data/sail_gozzo.json, kit/props/gozzo/sail_gozzo.res). Run from the repo root:
##   godot --headless --path godot -s tests/sail_gozzo_test.gd
## Above all: the rules read the same numbers with the switch on or off, a boat keeps its colours, and its goods lie in the boat and in nothing else.

var fails := 0
var checks := 0
var world := Node3D.new()


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	root.add_child(world)
	PropKit.ready()
	Trades.ready()
	Cargo.ready()
	Routes.ready()
	Boatyard.ready()
	Voyages.ready()
	HarbourMaster.ready()
	_rules()
	_boat()
	_colours()
	_goods()
	print("Sailing gozzo tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _facts() -> String:
	var out := []
	for k in ["gozzo", "gozzo_vela", "tartana", "leudo"]:
		out.append_array([BoatSizes.scale(k), BoatSizes.length(k), PropKit.size(k), PropKit.size(k, "Beached"), Mooring.size_of(k), Routes.depth_need(k)])
	for n in [1, 2, 4, 6, 8, 20]:
		out.append_array([Cargo.count("gozzo_vela", n), Cargo.signature("gozzo_vela", {"stone": n, "wine": n / 2}), Cargo.boat("gozzo_vela").hold])
	out.append_array([Routes.cfg.boats, Boatyard.cfg, Voyages.cfg.boats])
	return str(out)


func _rules() -> void:
	StoneRun.set_on("sail_gozzo", false)
	var was := _facts()
	StoneRun.set_on("sail_gozzo", true)
	ok(_facts() == was, "every size, depth, room, hold, price and load the rules read is the same with the new boat and the old")
	ok(absf(BoatSizes.length("tartana") - 13.125) < 0.01, "the tartana, reckoned from this boat's old size, is still 13.1 m over all")


func _tris(m: ArrayMesh) -> int:
	var n := 0
	for i in m.get_surface_count():
		n += m.surface_get_array_index_len(i) / 3
	return n


func _boat() -> void:
	StoneRun.set_on("sail_gozzo", false)
	var old := PropKit.add(world, "gozzo_vela", Vector3.ZERO, 0.0, "Sailing")
	ok(old != null and not old.has_meta("sail_gozzo") and not old.has_meta("hull_key"), "switch off: the boat of v1.403")
	old.free()
	StoneRun.set_on("sail_gozzo", true)
	var sails := {}
	for v in ["Afloat", "Sailing", "Beached"]:
		var b := PropKit.add(world, "gozzo_vela", Vector3.ZERO, 0.0, v)
		var parts := b.get_node("Boat").find_children("*", "MeshInstance3D", true, false)
		var n := 0
		var drawn := 0
		for p: MeshInstance3D in parts:
			n += _tris(p.mesh)
			drawn += p.mesh.get_surface_count()
		ok(parts.size() == 3 and drawn == 3, "%s: three parts, each drawn at once (%d, %d)" % [v, parts.size(), drawn])
		ok(n < 10000, "%s: fewer than 10,000 triangles with its rig (%d)" % [v, n])
		ok(b.get_meta("hull_key", "") == "gozzo_new", "%s: the sea makes the rowing gozzo's hole for it" % v)
		ok(not b.get_node("Boat/Hull").has_meta("not_hull") and b.get_node("Boat/Rig").has_meta("not_hull") and b.get_node("Boat/Fittings").has_meta("not_hull"), "%s: only the hull counts as the hull" % v)
		var up: float = b.get_node("Boat/Rig").get_instance_shader_parameter("sail").x
		sails[v] = up
		if v == "Beached":
			ok(b.get_node("Boat").transform != Transform3D.IDENTITY and b.has_node("Beached_rollers"), "hauled out it leans on two rollers")
		b.free()
	ok(sails.Sailing == 1.0 and sails.Afloat == 0.0 and sails.Beached == 0.0, "the sail is up at sea and rolled up at a berth and ashore")
	# the one hull of both boats: every corner of this one is a corner of the rowing gozzo's
	GozzoNew.ready()
	var its := {}
	for q: Vector3 in (load("res://kit/props/gozzo/gozzo.res").get_meta("gozzo").boat as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		its[q.snappedf(0.001)] = true
	var other := 0
	for q: Vector3 in SailGozzo._hull.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		other += 0 if its.has(q.snappedf(0.001)) else 1
	ok(other == 0, "its hull is the rowing gozzo's, corner for corner (%d others)" % other)
	# rudder and tiller turn together about their own line, and nothing else does
	var A := SailGozzo._fittings.surface_get_arrays(0)
	var a := BigRig.v3(SailGozzo.cfg.rig.rudder_axis[0])
	var turns := AABB(a, Vector3.ZERO)
	var some := false
	for i in (A[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		if A[Mesh.ARRAY_TEX_UV2][i].y > 0.5:
			turns = turns.expand(A[Mesh.ARRAY_VERTEX][i])
			some = true
	ok(some and turns.end.z < -2.3 and turns.end.x < 0.2 and turns.position.y < 0.0, "what turns is the rudder and its tiller (%s)" % str(turns))


func _colours() -> void:
	var H: Array = Trades.cfg.boats.hulls
	var seen := {}
	var differ := true
	for k in 6:
		var c := SailGozzo.colours("route", k)
		ok(c == SailGozzo.colours("route", k), "boat %d has one colour, however often it is asked" % k)
		seen[c.HullPaint] = true
		differ = differ and c.HullPaint != SailGozzo.colours("route", k + 1).HullPaint
		ok(H.any(func(h): return Color(h[0], h[1], h[2]).is_equal_approx(c.HullPaint)), "boat %d wears a colour of the fishing boats' list" % k)
	ok(differ and seen.size() >= mini(6, H.size()), "one boat after the other has another colour (%d colours in 6 boats)" % seen.size())
	var paints := {}
	for v in ["Afloat", "Sailing", "Beached"]:
		var b := PropKit.add(world, "gozzo_vela", Vector3.ZERO, 0.0, v, SailGozzo.colours("route", 2))
		for p in ["Boat/Hull", "Boat/Fittings"]:
			paints[str([b.get_node(p).get_instance_shader_parameter("hull"), b.get_node(p).get_instance_shader_parameter("trim")])] = true
		b.free()
	ok(paints.size() == 1, "one boat, one colour: sail up, rolled up, hauled out, hull and rudder")


## The box of a piece of goods in the boat, a little smaller than it is (it may touch).
func _box(e: Dictionary) -> AABB:
	var n := PropKit.add(world, e.prop, e.at, e.yaw, e.variant)
	n.scale *= e.scale
	var b := AABB()
	var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var way := m.transform
		var up := m.get_parent()
		while up != world and up is Node3D:
			way = (up as Node3D).transform * way
			up = up.get_parent()
		var x: AABB = way * m.get_aabb()
		b = x if first else b.merge(x)
		first = false
	n.free()
	return AABB(b.position + Vector3(0.02, 0.05, 0.02), (b.size - Vector3(0.04, 0.07, 0.04)).maxf(0.01))


func _goods() -> void:
	var faces := {}
	for part in [["the hull", SailGozzo._hull], ["mast, rudder or oars", SailGozzo._fittings]]:
		faces[part[0]] = (part[1] as ArrayMesh).get_faces()
	var S: Dictionary = SailGozzo.numbers()
	ok((S.load as Array).size() == (Cargo.cfg.boats.gozzo_vela.places as Array).size(), "as many places for goods as the old boat had")
	for g in Cargo.cfg.goods.keys() + ["something new"]:
		var boxes := []
		for e in Cargo.pieces("gozzo_vela", {g: 99}):
			var b := _box(e)
			for o: AABB in boxes:
				var both := o.intersection(b)
				ok(not o.intersects(b) or minf(both.size.x, both.size.z) < 0.03, "%s: no piece in another (%s)" % [g, str(both.size)])
			boxes.append(b)
			for name in faces:
				var F: PackedVector3Array = faces[name]
				var hits := 0
				for i in range(0, F.size(), 3):
					for k in 3:
						if b.has_point(F[i + k]) or b.intersects_segment(F[i + k], F[i + (k + 1) % 3]):
							hits += 1
				ok(hits == 0, "%s at %s lies clear of %s (%d edges in it, box %s)" % [g, str(e.at), name, hits, str(b)])
		ok(boxes.size() == S.load.size(), "%s: a full boat has goods in every place" % g)
