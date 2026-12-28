extends RefCounted
## U2 (25 Dec 2026): trees and boats' places on the beach keep clear of each other. Counts over a save:
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/trees_and_boats.gd
## With --put a boat is given the very place where a tree stands, as Adam saw it; with --putat=x,z --shot=FILE the place nearest to that spot, and a picture is taken.
## It works out the ground itself, so it can be run on older versions too.

const QA := preload("res://tests/qa/qa.gd")

var m
var f


func _ground(at: Vector2, dir: Vector2, launch: float, z: Vector2) -> PackedVector2Array:
	return PackedVector2Array(HarbourMaster.strip(at - dir * z.x * 0.5, at + dir * maxf(launch, z.x * 0.5), z.y, 0.0))


func _off(p: Vector2, poly: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 0.0
	var d := INF
	for i in poly.size():
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()])))
	return d


## [kind, place] of every tree that stands (not of those hidden by the town).
func _trees() -> Array:
	var out := []
	for b in f.trees._batches:
		for i in b.at.size():
			if (b.mms[0] as MultiMesh).get_instance_transform(i).origin.y > -40.0:
				out.append([str((b.nodes[0] as Node).name).get_slice("_", 0), b.at[i]])
	return out


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true                             # (nothing is drawn while it counts)
	for i in 60:
		await m.get_tree().process_frame
	f.finish_steps()
	f.moorings().refresh()
	f._draw_moored(0.0)
	var clear := float(IslandTrees.cfg().clear)
	var z := Mooring.size_of("gozzo")
	var trees := _trees()
	var faults := 0
	var boats := 0
	for key in f.moorings().spots:
		var sp: Dictionary = f.moorings().spots[key]
		if str(sp.how) != "beach":
			continue
		boats += 1
		var g := _ground(sp.at, sp.beach.dir, float(sp.beach.launch), Vector2(Mooring.size_of(str(sp.kind)).x, float(sp.bm)))
		for t in trees:
			if (t[1] as Vector2).distance_to(sp.at) < 30.0 and _off(t[1], g) < clear:
				faults += 1
				print("Trees and boats: a %s stands %.1f m from the ground of the boat at %s" % [t[0], _off(t[1], g), str(sp.at)])
	var places := 0
	var taken := {}
	var palms := {}
	for tid in Towns.ids():
		for s in f.moorings().beach(tid):
			places += 1
			var g := _ground(s.at, s.dir, float(s.launch), z)
			for k in trees.size():
				if not taken.has(k) and (trees[k][1] as Vector2).distance_to(s.at) < 30.0 and _off(trees[k][1], g) < clear:
					taken[k] = s
					if str(trees[k][0]).to_lower().contains("palm"):
						palms[k] = s
	var kinds := {}
	for k in taken:
		kinds[trees[k][0]] = int(kinds.get(trees[k][0], 0)) + 1
	print("Trees and boats: %d trees stand; %d boats lie on beaches, %d trees too near them; %d places on beaches where one could lie, %d trees there now (%s)" % [trees.size(), boats, faults, places, taken.size(), str(kinds)])
	if QA.has("put") and not taken.is_empty():                     # a boat is given the place where a tree stands
		var k: int = (palms if not palms.is_empty() else taken).keys()[0]
		var s: Dictionary = taken[k]
		var spots: Dictionary = f.moorings().spots
		for key in spots:
			if str(spots[key].kind) == "gozzo":
				var sp: Dictionary = spots[key]
				sp.how = "beach"
				sp.at = s.at
				sp.beach = s
				f.moorings().version += 1
				if f.trees.has_method("boats_moved"):
					f.trees.boats_moved()
				var left := 0
				for t in _trees():
					if _off(t[1], _ground(s.at, s.dir, float(s.launch), z)) < clear:
						left += 1
				print("Trees and boats: a boat is given the place of a %s at %s: %d trees stand there now" % [trees[k][0], str(trees[k][1]), left])
				faults += left
				break
	if QA.arg("putat") != "":                                            # --putat=x,z --shot=FILE: a gozzo is given the place on the beach nearest to that spot, and a picture
		var want := Vector2.INF
		var near := INF
		if QA.arg("putat") == "tree":                                     # --putat=tree: the place in whose middle a tree stands (it is written down, so that a second run can go to it by its x,z)
			for tid in Towns.ids():
				for s in f.moorings().beach(tid):
					for t in trees:
						if want == Vector2.INF or (t[1] as Vector2).distance_to(s.at) < near:
							near = (t[1] as Vector2).distance_to(s.at)
							want = s.at
			print("Trees and boats: PLACE %.3f,%.3f, a tree stands %.2f m from the boat's middle" % [want.x, want.y, near])
		else:
			var w := QA.arg("putat").split(",")
			want = Vector2(float(w[0]), float(w[1]))
		await _picture(z, want)
	print("Trees and boats: %s" % ("PASS" if faults == 0 else "FAIL: %d" % faults))
	m.get_tree().quit()


func _picture(z: Vector2, want: Vector2) -> void:
	var best := {}
	for tid in Towns.ids():
		for s in f.moorings().beach(tid):
			if best.is_empty() or (s.at as Vector2).distance_to(want) < (best.at as Vector2).distance_to(want):
				best = s
	var spots: Dictionary = f.moorings().spots
	for key in spots:
		if str(spots[key].how) == "beach":
			var sp: Dictionary = spots[key]
			var d: Vector2 = sp.beach.dir
			print("Trees and boats: the boat's turn %.3f, worked out %.3f" % [fposmod(float(sp.yaw), TAU), fposmod(atan2(d.x, d.y), TAU)])
			sp.at = best.at
			sp.beach = best
			sp.yaw = atan2((best.dir as Vector2).x, (best.dir as Vector2).y)
			sp.poly = Array(HarbourMaster.hull(best.at, best.dir, z.x, z.y, 0.0, 0.0))
			f.moorings().version += 1
			break
	f._boats_sig = ""
	f._draw_boats()
	if f.trees.has_method("boats_moved"):
		f.trees.boats_moved()
	QA.prep(m, float(QA.arg("hour", "11")))
	var dir: Vector2 = best.dir
	QA.look(m, Vector3((best.at as Vector2).x, float(best.y) + 1.0, (best.at as Vector2).y), rad_to_deg(atan2(dir.x, dir.y)) + float(QA.arg("turn", "50")), -22.0, float(QA.arg("dist", "19")))
	m.get_viewport().disable_3d = false
	await QA.snap(m, QA.arg("shot"), 12)
	print("Trees and boats: a picture of the boat at %s" % str(best.at))
