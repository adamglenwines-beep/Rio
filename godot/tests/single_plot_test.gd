extends SceneTree
## PLOT1 (31 Dec 2026): what scripts/single_plot.gd makes of an outline: walls a house can have. A thousand odd shapes, always the same ones.
##   godot --headless --path godot -s tests/single_plot_test.gd
const Rules := preload("res://scripts/single_plot.gd")
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	Rules.ready()
	var H: Dictionary = Rules.cfg.house
	ok(Rules._crossed(PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(0, 8), Vector2(8, 9)])), "crossed sides are seen")
	ok(not Rules._crossed(PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(8, 8), Vector2(0, 9)])), "a plain shape does not cross")
	ok(not Rules._crossed(PackedVector2Array([Vector2(0, 0), Vector2(8, 0), Vector2(3, 3), Vector2(0, 9)])), "a dent is no crossing")
	for c in [["narrow", [[0, 0], [3.6, 0], [3.6, 9], [0, 9]]], ["shallow", [[0, 0], [8, 0], [8, 3], [0, 3]]], ["front", [[0, 0], [2, 0], [8, 8], [-4, 8]]], ["", [[0, 0], [7, 0], [7, 9], [0, 9]]]]:
		var T := Rules._tidy(PackedVector2Array(c[1].map(func(q): return Vector2(q[0], q[1]))))
		ok(T.why == c[0], "%s: \"%s\", it should be \"%s\"" % [str(c[1]), T.why, c[0]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var houses := 0
	for i in 1000:
		var P := PackedVector2Array([Vector2.ZERO, Vector2(rng.randf_range(2.5, 9.6), 0)])      # its front, then corners round to the left
		var k := rng.randi_range(1, 5)
		for j in k:
			var a := PI * (j + rng.randf_range(0.2, 0.9)) / k
			P.append(Vector2(P[1].x * 0.5 + cos(a) * rng.randf_range(2.0, 7.0), sin(a) * rng.randf_range(3.0, 13.0)))
		if Geometry2D.triangulate_polygon(P).is_empty() or Rules._crossed(P):
			continue
		var T := Rules._tidy(P)
		if T.why != "":
			ok(Rules.words(T.why) != T.why, "\"%s\" has its words" % T.why)
			continue
		houses += 1
		var q := PackedVector2Array(T.poly)
		var m := q.size()
		var fine := m >= 3 and m <= int(H.corners_most) + 1 and absf(q[0].y) < 0.07 and absf(q[1].y) < 0.07 and q[0].distance_to(q[1]) >= float(H.front_least) - 0.01
		var turn := 0.0
		for j in m:
			fine = fine and Rules._deg(q, j) >= float(H.corner_least) - 0.5 and q[j].distance_to(q[(j + 1) % m]) >= float(H.side_least) - 0.05
			var cr := Rules._cr(q, j)
			fine = fine and (turn == 0.0 or cr * turn > -0.05)
			turn = cr if turn == 0.0 else turn
		var over := 0.0                                            # nothing of it lies outside the shape
		for r in Geometry2D.clip_polygons(q, P):
			over += absf(PlotDraw._area(r))
		ok(fine and over < 0.8, "shape %d: %s became %s, %.2f m2 outside" % [i, str(P), str(q), over])
	ok(houses > 300, "%d of the shapes make a house" % houses)
	print("Single plot test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
