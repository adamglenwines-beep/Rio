extends SceneTree
## D6: a roof stays by its house. Two walls nearly in line, one with an eave and one without, once made a strip of tiles 120 m long.
##   godot --headless --path godot -s tests/roof_corners_test.gd

const K := preload("res://scripts/kit_house.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A house 9 m along the lane and 7 m deep whose back wall is bent by `deg` in its middle: walls 0 front, 1 side, 2 and 3 the two halves of the back, 4 side.
func house(deg: float) -> Array:
	return [Vector2(-4.5, 3.5), Vector2(4.5, 3.5), Vector2(4.5, -3.5), Vector2(0.0, -3.5 - 4.5 * tan(deg_to_rad(deg))), Vector2(-4.5, -3.5)]


## Outward normals and a point on each edge line, as roof_polygon has them: out 0.55 m with an eave, 0.14 m at an open side, 0.02 m against a neighbour.
func lines(pts: Array, eaves: Array, open: Array) -> Array:
	var nrm := []
	var eave := []
	for i in pts.size():
		var d: Vector2 = (pts[(i + 1) % pts.size()] - pts[i]).normalized()
		nrm.append(Vector2(-d.y, d.x))
		eave.append(pts[i] + nrm[i] * (0.55 if i in eaves else (0.14 if i in open else 0.02)))
	return [nrm, eave]


func far(pts: Array, q: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(q, PackedVector2Array(pts)):
		return 0.0
	var m := INF
	for i in pts.size():
		m = minf(m, Geometry2D.get_closest_point_to_segment(q, pts[i], pts[(i + 1) % pts.size()]).distance_to(q))
	return m


func area(poly: Array) -> float:
	var a := 0.0
	for i in poly.size():
		a += (poly[i] as Vector2).cross(poly[(i + 1) % poly.size()])
	return absf(a) * 0.5


func _init() -> void:
	var worst := 0.0
	for deg: float in [0.0, 0.01, -0.01, 0.25, -0.25, 1.0, -1.0, 5.0, -5.0, 12.0]:
		for eaves: Array in [[0, 2], [0, 3], [0, 1, 2], [0, 3, 4], [0, 1, 2, 3, 4]]:
			for open: Array in [[], [1, 2, 3, 4]]:
				var pts := house(deg)
				var L := lines(pts, eaves, open)
				for e: Array in K.roof_corners(pts, L[0], L[1]):
					worst = maxf(worst, maxf(far(pts, e[0]), far(pts, e[1])))
				# the whole roof as it is drawn: how far it reaches, and how much ground its slopes cover (drawn as one colour, so that they can be told apart)
				var mb := MeshBuilder.new()
				var sides := []
				for i in 5:
					sides.append(i in open)
				K.roof_polygon(mb, pts, 6.0, 0.55, deg_to_rad(23.0), "slopes", eaves, sides)
				var most := 0.0
				for name: String in mb.surf:
					for q: Vector3 in mb.surf[name].v:
						most = maxf(most, far(pts, Vector2(q.x, q.z)))
				var ground := 0.0
				var v: PackedVector3Array = mb.surf["slopes"].v
				for k in range(0, v.size(), 3):
					ground += absf(Vector2(v[k + 1].x - v[k].x, v[k + 1].z - v[k].z).cross(Vector2(v[k + 2].x - v[k].x, v[k + 2].z - v[k].z))) * 0.5
				var edge := []
				for e: Array in K.roof_corners(pts, L[0], L[1]):
					edge.append(e[0])
					if e[0] != e[1]:
						edge.append(e[1])
				ok(most < 1.21, "bent %.2f degrees, eaves %s: the roof stays by the house (%.1f m past it)" % [deg, str(eaves), most])
				ok(absf(ground - area(edge)) < 0.05, "bent %.2f degrees, eaves %s, open %s: the slopes cover the roof once, no more and no less (%.2f of %.2f square metres)" % [deg, str(eaves), str(open), ground, area(edge)])
	ok(worst < 1.21, "no corner of a roof lies far from its house (%.2f m)" % worst)
	# ordinary houses: the corners are where the lines cross, as ever
	for one: Array in [[[Vector2(-4, 3), Vector2(4, 3), Vector2(4, -3), Vector2(-4, -3)], [0, 2]], [[Vector2(-4, 3), Vector2(4, 3.6), Vector2(4.4, -3), Vector2(0, -5.5), Vector2(-4, -3)], [0, 1, 2, 3, 4]]]:
		var pts: Array = one[0]
		var L := lines(pts, one[1], [])
		var got := K.roof_corners(pts, L[0], L[1])
		for i in pts.size():
			var j := (i - 1 + pts.size()) % pts.size()
			ok(got[i][0] == got[i][1] and got[i][0] == K._line_cross(L[1][j], L[0][j], L[1][i], L[0][i]), "an ordinary corner is where the two edges cross")
	print("Roof corner tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
