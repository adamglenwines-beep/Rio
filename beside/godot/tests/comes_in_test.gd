extends SceneTree
## N35: boats come in to their places like boats (scripts/comes_in.gd). Run from the repo root:
##   godot --headless --path godot -s tests/comes_in_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _init() -> void:
	ComesIn.ready()
	# how fast: there at the same second, never backwards, and slow at the end
	for leg in [[44.0, 62.0, 4.0 / 44.0, "gozzo"], [90.0, 133.0, 4.0 / 90.0, "gozzo"], [212.0, 500.0, 12.0 / 212.0, "gozzo"], [212.0, 640.0, 12.0 / 212.0, "tartana"], [260.0, 990.0, 12.0 / 260.0, "leudo"], [24.0, 30.0, 0.17, "gozzo"]]:
		var secs: float = leg[0]
		var m: float = leg[1]
		var was := -0.0001
		var on_ := true
		var fastest := 0.0
		for i in 2001:
			var u := ComesIn.gone(i / 2000.0, leg[2], secs, m, leg[3])
			on_ = on_ and u >= was - 0.0000001
			fastest = maxf(fastest, (u - was) * m / (secs / 2000.0))
			was = u
		ok(on_ and ComesIn.gone(0.0, leg[2], secs, m, leg[3]) == 0.0 and ComesIn.gone(1.0, leg[2], secs, m, leg[3]) == 1.0, "%s: it goes on and on and is there at its second" % [leg])
		var usual := m / (secs * (1.0 - float(leg[2])))
		ok(fastest <= usual * 1.35, "%s: hardly faster on the way there (%.2f for %.2f)" % [leg, fastest, usual])
		var soft := (1.0 - ComesIn.gone(1.0 - 1.0 / secs, leg[2], secs, m, leg[3])) * m
		ok(soft < 0.3, "%s: a soft touch (%.2f m in its last second)" % [leg, soft])
	var there := 0.0
	for i in 1000:                                             # where a rowed gozzo is in its last 15 metres
		if (1.0 - ComesIn.gone(i / 1000.0, 4.0 / 90.0, 90.0, 133.0)) * 133.0 > 15.0:
			there = i / 1000.0
	ok((1.0 - there) * 90.0 > 13.0, "a rowed gozzo takes its time over the last 15 metres (%.1f s)" % ((1.0 - there) * 90.0))
	# which way: a boat that lies bow on to a quay between two others, and whose course runs along the quay
	var course := PackedVector2Array([Vector2(-80, 14), Vector2(-20, 13), Vector2(0, 12.5), Vector2(0, 4)])
	var size := Mooring.size_of("gozzo")
	var hard := [HarbourMaster.solid([Vector2(-40, -3), Vector2(40, -3), Vector2(40, 0), Vector2(-40, 0)])]
	for x in [-3.3, 3.3]:
		hard.append(HarbourMaster.solid(HarbourMaster.hull(Vector2(x, 4), Vector2(0, -1), size.x, size.y)))
	var deep := func(p: Vector2) -> bool: return p.y > 1.0
	var w := ComesIn.bend(course, PI, "gozzo", hard, deep)
	ok(not w.is_empty(), "there is a way in")
	if not w.is_empty():
		ok((w.at[-1] as Vector2).distance_to(Vector2(0, 4)) < 0.01 and absf(angle_difference(w.yaw[-1], PI)) < 0.001, "it ends at its place, as it lies there")
		var most := 0.0
		var jump := 0.0
		var slid := 0.0
		for i in range(1, w.at.size()):
			var d: Vector2 = w.at[i] - w.at[i - 1]
			most = maxf(most, absf(rad_to_deg(angle_difference(w.yaw[i - 1], w.yaw[i]))) / maxf(0.05, d.length()))
			jump = maxf(jump, d.length())
			slid = maxf(slid, absf(rad_to_deg(angle_difference(atan2(d.x, d.y), w.yaw[i]))))
		ok(most < 22.0 and jump < 0.8, "a wide bend, no spinning (%.1f degrees a metre)" % most)
		ok(slid > 4.0 and slid < 30.0, "its stern slides out in it (%.1f degrees)" % slid)
		ok(ComesIn._clear(w, size, hard, deep, 0.0), "and it touches nobody")
		var p := ComesIn.pose(w, float(w.long), 1.0)
		ok((p.at as Vector2).distance_to(BoatRoutes.along(course, 1.0 - float(w.long) / BoatRoutes.length(course)).at) < 0.05 and absf(float(p.yaw) - 1.0) < 0.001, "it leaves its course without a jump")
		var last := -1.0
		var even := true
		for i in 901:
			var u := ComesIn.behind(w, i / 900.0, 0.05, 90.0, BoatRoutes.length(course))
			even = even and u >= last
			last = u
		ok(even and last == 1.0, "and is there at its second on the new way, too")
	hard.append(HarbourMaster.solid([Vector2(-60, 5), Vector2(60, 5), Vector2(60, 9), Vector2(-60, 9)]))
	ok(ComesIn.bend(course, PI, "gozzo", hard, deep).is_empty(), "shut in: it comes the old way")
	# the touch
	ok(ComesIn.rock(-1.0, 1.0) == Vector2.ZERO and ComesIn.rock(99.0, 1.0) == Vector2.ZERO and ComesIn.rock(1.0, 10.0) == Vector2.ZERO, "no rocking before, long after, or at 10x")
	ok(absf(rad_to_deg(ComesIn.rock(0.5, 1.0).x)) > 0.8 and absf(rad_to_deg(ComesIn.rock(5.5, 1.0).x)) < 0.2, "it rocks, and comes to rest")
	print("Comes in tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
