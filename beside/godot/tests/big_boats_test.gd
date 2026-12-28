extends SceneTree
## Tests for the new tartana and leudo (T1: scripts/big_boats.gd, scripts/big_rig.gd, data/big_boats.json, kit/props/bigboats). Run from the repo root:
##   godot --headless --path godot -s tests/big_boats_test.gd
## Above all: with the switch on or off every rule reads the same numbers.

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	PropKit.ready()
	_rules()
	_files()
	_boats()
	_load()
	_away()
	print("Big boats tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## What the rules know of these boats, as one list.
func _facts() -> Array:
	var out := []
	for k in ["gozzo", "gozzo_vela", "tartana", "leudo"]:
		out.append_array([k, BoatSizes.scale(k), BoatSizes.length(k), PropKit.size(k), PropKit.size(k, "Beached"), Mooring.size_of(k), Routes.depth_need(k), Mooring._boat("x", k, 0, Vector2.ZERO, Vector2.ZERO)])
	for m in ["tartana", "leudo"]:
		for n in [1, 5, 12, 20, 40, 90]:
			out.append(Cargo.count(m, n))
			out.append(Cargo.signature(m, {"stone": n, "wine": n / 2}))
	out.append_array([Routes.cfg.boats, Outposts.cfg.get("boats", {}), Boatyard.cfg, Voyages.cfg.get("boats", {})])
	return out


func _rules() -> void:
	Routes.ready()
	Outposts.ready()
	Boatyard.ready()
	Voyages.ready()
	HarbourMaster.ready()
	StoneRun.set_on("big_boats", true)
	var now := str(_facts())
	StoneRun.set_on("big_boats", false)
	var was := str(_facts())
	StoneRun.set_on("big_boats", true)
	ok(now == was, "every size, depth, room, hold and price the rules read is the same with the new boats and the old")
	ok(absf(BoatSizes.length("tartana") - 13.125) < 0.01 and absf(BoatSizes.scale("tartana") - 0.7213) < 0.001, "the tartana is still 13.1 m over all")


func _files() -> void:
	for id in BigBoats.KINDS:
		for e in ["c", "n", "m"]:
			ok(ResourceLoader.exists("res://kit/props/bigboats/%s_%s.webp" % [id, e]), "the picture %s_%s is there" % [id, e])
		BigBoats.ready(id)
		var R: Dictionary = BigBoats.cfg[id].rig
		ok(absf(float(R.length) - BoatSizes.length(id)) < 0.1, "%s: made at its true size (%.2f m, the rules say %.2f)" % [id, R.length, BoatSizes.length(id)])
		ok(absf(float(R.beam) - Mooring.size_of(id).y) < 0.15, "%s: as broad as its berth is reckoned for (%.2f m)" % [id, R.beam])
		var rig: ArrayMesh = BigBoats._rig[id].mesh
		var L: Array = rig.get_meta("lighter")
		ok(int(L[0]) < 3500 and int(L[1]) < int(L[0]) * 0.6 and int(L[2]) < int(L[0]) * 0.25, "%s: yard, sails and ropes take %s triangles near, further and far" % [id, str(L)])
		var hull: ArrayMesh = BigBoats._hull[id].hull
		var tris := 0
		for i in hull.get_surface_count():
			tris += hull.surface_get_array_index_len(i) / 3
		ok(hull.get_surface_count() == 1 and rig.get_surface_count() == 1, "%s: two parts, each drawn at once" % id)
		var tag := {}
		for q: Vector2 in hull.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]:
			tag[snappedf(q.x, 0.01)] = true
		ok(tag.has(0.25) == (id == "leudo") and tag.has(0.75) == (id == "leudo") and tag.has(0.0) and tag.has(1.0), "%s: only the leudo's thin stripes are marked to run together far off (%s)" % [id, str(tag.keys())])
		ok(tris + int(L[0]) < 10000, "%s: %d triangles in all" % [id, tris + int(L[0])])
		ok(float(BigBoats.cfg[id].sail.ties) * 4 + 1 > 0 and (BigBoats.cfg[id].sail.belly as Array).size() == 4 and (BigBoats.cfg[id].sail.swing as Array).size() == 4, "%s: the sail's numbers are whole" % id)
		var v: PackedVector3Array = rig.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var box: AABB = rig.custom_aabb
		ok(Array(v).all(func(p): return box.has_point(p)), "%s: the rig lies inside the box it is looked for in" % id)


func _boats() -> void:
	var holder := Node3D.new()
	for id in BigBoats.KINDS:
		var b := PropKit.add(holder, id, Vector3.ZERO, 30.0, "Afloat", {"HullPaint": Color.RED})
		ok(BigBoats.is_new(b) and b.scale.is_equal_approx(Vector3.ONE) and BigBoats.kind_of(b) == id, "%s: drawn at its own size" % id)
		ok(b.find_children("*", "MeshInstance3D", true, false).size() == 2, "%s: two parts" % id)
		ok(str(b.get_meta("sail_state")) == "berth", "%s: afloat, its sail is rolled up" % id)
		ok(str(PropKit.add(holder, id, Vector3.ZERO, 0.0, "Sailing").get_meta("sail_state")) == "sea", "%s: sailing, it is set" % id)
		ok(b.get_node("Boat/Hull").get_instance_shader_parameter("hull").is_equal_approx(Vector3(1, 0, 0)), "%s: it wears its own colour" % id)
		var half: Vector2 = b.get_meta("hull_half")
		var R: Dictionary = BigBoats.cfg[id].rig
		ok(half.x < float(R.hull_length) * 0.5 and half.x > float(R.hull_length) * 0.33 and half.y <= float(R.beam) * 0.5, "%s: it rides the waves by its hull alone (%s)" % [id, str(half)])
		for bow in [true, false]:
			var p := BigBoats.bitt(b, bow, -1.0)
			ok(p.x <= 0.0 and BigBoats.bitt(b, bow, 1.0).x >= 0.0 and (p.z > 0.0) == bow and absf(p.x) < float(R.beam) * 0.5, "%s: its bitts are aboard" % id)
		# the hole in the sea fits the planking at every height
		var hole := Sea.hull_shape(b)
		var skin: PackedVector3Array = BigBoats._hull[id].skin
		var out := 0.0
		var lo := float(Sea.cfg.get("hulls", {}).get("low", -0.6))
		var hi := float(Sea.cfg.get("hulls", {}).get("high", 0.9))
		for q in skin:
			if q.y > lo and q.y < hi and absf(q.z) < float(hole.reach) * 0.9:
				var r := clampi(roundi((q.y - lo) / (hi - lo) * 15.0), 0, 15)
				var i := clampi(roundi((q.z + float(hole.reach)) / (2.0 * float(hole.reach)) * 63.0), 0, 63)
				out = maxf(out, absf(q.x) - float(hole.half[r * 64 + i]))
		ok(out < 0.16, "%s: no plank reaches further than the hole in the sea (%.2f m)" % [id, out])
		ok(absf(float(hole.reach) * 2.0 - float(R.hull_length)) < 1.2, "%s: the hole is as long as the hull (%.1f m)" % [id, float(hole.reach) * 2.0])
		ok(FileAccess.get_file_as_string("res://shaders/water.gdshader").contains("hull_reach[%d]" % Sea.HULL_KINDS), "the sea and its shader know the same number of hulls") if id == "leudo" else null
		var beached := PropKit.add(holder, id, Vector3.ZERO, 0.0, "Beached")
		ok(beached.get_node_or_null("Rollers") != null and (beached.get_node("Boat") as Node3D).position.y > 0.5, "%s: on the beach it lies on its rollers" % id)
		var logs: Array = (beached.get_node("Rollers") as MeshInstance3D).mesh.surface_get_arrays(0)
		var inside := 0                                      # faces that would be seen from within only, black and flat
		for i in range(0, logs[Mesh.ARRAY_VERTEX].size(), 3):
			var q: PackedVector3Array = logs[Mesh.ARRAY_VERTEX].slice(i, i + 3)
			inside += int((q[2] - q[0]).cross(q[1] - q[0]).dot(logs[Mesh.ARRAY_NORMAL][i]) <= 0.0)
		ok(inside == 0 and logs[Mesh.ARRAY_INDEX] == null, "%s: rollers and props have their outside out (%d faces wrong)" % [id, inside])
		BigBoats.lie(beached, func(x: float, z: float) -> float: return 5.0 + x * 0.05 + z * 0.12)
		var fore := beached.transform * Vector3(0, 0, 3)
		var aft := beached.transform * Vector3(0, 0, -3)
		ok(absf(fore.y - 5.0 - fore.z * 0.12) < 0.1 and absf(aft.y - 5.0 - aft.z * 0.12) < 0.1, "%s: on a slope it lies along the slope (%.2f, %.2f)" % [id, fore.y, aft.y])
		# where ropes are made fast on the hull there is wood: the jib's cleats on the rail, the turns round the stem
		var F: Dictionary = BigBoats.cfg[id].sail.fast
		var solid: PackedVector3Array = (BigBoats._hull[id].hull as ArrayMesh).get_faces()
		var cleat := BigRig.v3(F.jib)
		ok(absf(_first(solid, cleat + Vector3.UP, Vector3.DOWN).y - cleat.y) < 0.03, "%s: the jib's cleat stands on the rail" % id)
		ok(absf(_first(solid, Vector3(-3, F.stem[0], F.stem[1]), Vector3.RIGHT).x + float(F.stem[2])) < 0.03, "%s: the turns of rope lie round the stem" % id)
	holder.free()


## The first thing a straight line meets, of these triangles.
func _first(faces: PackedVector3Array, from: Vector3, way: Vector3) -> Vector3:
	var best := Vector3.INF
	for i in range(0, faces.size(), 3):
		var hit = Geometry3D.ray_intersects_triangle(from, way, faces[i], faces[i + 1], faces[i + 2])
		if hit != null and from.distance_to(hit) < from.distance_to(best):
			best = hit
	return best


func _load() -> void:
	for id in BigBoats.KINDS:
		var R: Dictionary = BigBoats.cfg[id].rig
		ok((R.load as Array).size() == (Cargo.cfg.boats[id].places as Array).size(), "%s: as many places on deck as before" % id)
		for p in R.load:
			ok(absf(p[0]) < float(R.beam) * 0.5 - 0.3, "%s: the place at %s is inside the rail" % [id, str(p)])
			var H: Dictionary = R.hatch
			ok(absf(p[0]) > float(H.width) * 0.5 or absf(float(p[2]) - float(H.centre[2])) > float(H.length) * 0.5, "%s: the place at %s is not on the hatch" % [id, str(p)])
		ok(Cargo.pieces(id, {}).is_empty(), "%s: empty when empty" % id)
		ok(Cargo.pieces(id, {"stone": 1}).size() == 1 and Cargo.pieces(id, {"stone": 999}).size() == (R.load as Array).size(), "%s: from one piece to all of them" % id)
	# what lies on deck and what ties the boat is drawn like the boat: stone with a surface, a mooring line as fine as the rig's own ropes
	var holder := Node3D.new()
	var owns := {}
	for p in Cargo.pieces("leudo", {"stone": 999}):
		var block := PropKit.add(holder, str(p.prop), p.at, float(p.yaw), str(p.variant), {"Stone": Color(0.5, 0.47, 0.43)}, float(p.scale))
		var mi: MeshInstance3D = block.find_children("*", "MeshInstance3D", true, false)[0]
		var m := mi.get_active_material(0) as ShaderMaterial
		ok(m != null and m.get_shader_parameter("stone_c") is Texture2D and m.get_shader_parameter("stone_n") is Texture2D, "a block of stone has the picture and the bumps of real stone")
		owns[mi.get_instance_shader_parameter("own")] = true
	ok(owns.size() == Cargo.pieces("leudo", {"stone": 999}).size(), "and no two on a deck are alike")
	HarbourMaster.ready()
	var b := PropKit.add(holder, "tartana", Vector3.ZERO, 0.0, "Afloat")
	Mooring.new(null).tie(b, {"how": "buoy", "yaw": 0.0, "at": Vector2.ZERO, "kind": "tartana", "float": Vector2(0, 14), "id": {"host": "buoy"}})
	var line: MeshInstance3D = b.get_node("MooringLine")
	var A := line.mesh.surface_get_arrays(0)
	var from := INF
	var to := INF
	for i in (A[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		from = minf(from, A[Mesh.ARRAY_VERTEX][i].distance_to(BigBoats.bitt(b, true, 0.0)))
		to = minf(to, A[Mesh.ARRAY_VERTEX][i].distance_to(Vector3(0, 0.1, 14)))
		ok(absf(A[Mesh.ARRAY_TEX_UV][i].x) == 1.0, "each corner of a mooring line is on one of its two edges") if i < 2 else null
	ok(from < 0.001 and to < 0.001, "it runs from the boat's bitt to the buoy")
	holder.free()


func _away() -> void:
	StoneRun.set_on("big_boats", false)
	var holder := Node3D.new()
	for id in BigBoats.KINDS:
		var b := PropKit.add(holder, id, Vector3.ZERO, 0.0, "Sailing")
		ok(not BigBoats.is_new(b) and b.scene_file_path.ends_with(id + ".glb") and absf(b.scale.x - BoatSizes.scale(id)) < 0.0001 and BigBoats.kind_of(b) == id, "switched off: the old %s, at the size it had" % id)
		BigBoats.stand(b, "berth")                             # (does nothing to it)
		ok(b.get_child_count() == 1 and str(b.get_child(0).name) == "Sailing", "and its sail as it was")
	ok(Cargo.pieces("leudo", {"stone": 99})[0].at.is_equal_approx(Vector3(-0.95, 1.21, 1.2)), "the old decks keep their places")
	StoneRun.set_on("big_boats", true)
	holder.free()
