extends SceneTree
## Y3: where the paving ends at open ground (scripts/sand_edge.gd): only open edges get sand, the paving itself keeps its place and size, the strip outside lies on the ground.
## godot --headless --path godot -s tests/sand_edge_test.gd

var checks := 0
var failed := 0


func ok(what: String, is_so: bool) -> void:
	checks += 1
	if not is_so:
		failed += 1
		print("NOT SO: ", what)


func ground(_p: Vector2) -> float:
	return 2.0


## The area of what lies on the paving (nearness to 1 at the most) and of the strips outside it, and the largest nearness met.
func measure(mb: MeshBuilder, m := "p") -> Dictionary:
	var out := {"in": 0.0, "out": 0.0, "most": 0.0, "low": INF, "high": -INF, "n": 0}
	var s: Dictionary = mb.surf.get(m, {"v": [], "uv": []})
	for i in range(0, s.v.size(), 3):
		var area := absf(Vector2(s.v[i + 1].x - s.v[i].x, s.v[i + 1].z - s.v[i].z).cross(Vector2(s.v[i + 2].x - s.v[i].x, s.v[i + 2].z - s.v[i].z))) * 0.5
		var most := maxf(maxf(maxf(s.uv[i].x, s.uv[i].y), maxf(s.uv[i + 1].x, s.uv[i + 1].y)), maxf(s.uv[i + 2].x, s.uv[i + 2].y))
		out["out" if most > 1.001 else "in"] += area
		out.most = maxf(out.most, most)
		out.n += 1
		for k in 3:
			out.low = minf(out.low, s.v[i + k].y)
			out.high = maxf(out.high, s.v[i + k].y)
	return out


func _init() -> void:
	var E := SandEdge.numbers()
	var reach := float(E.reach)
	var wide := float(E.out)
	ok("on the edge 1, `reach` inside 0, outside more than 1", is_equal_approx(SandEdge.near(0.0, reach), 1.0) and is_zero_approx(SandEdge.near(reach, reach)) and SandEdge.near(-wide, reach) > 1.0)
	var c := SandEdge.corner(Vector2(1, 0), Vector2(0, 1), 0.4)
	ok("a square corner's outer point is as far from both edges", c.is_equal_approx(Vector2(0.4, 0.4)))
	ok("a straight run keeps its width", SandEdge.corner(Vector2(1, 0), Vector2(1, 0), 0.4).is_equal_approx(Vector2(0.4, 0)))
	ok("a sharp corner does not run away", SandEdge.corner(Vector2(1, 0), Vector2(-0.9, 0.436).normalized(), 0.4).length() <= 0.81)
	# a piece of paving of 3 by 2 metres
	var w := [Vector2(0, 0), Vector2(3, 0), Vector2(3, 2), Vector2(0, 2)]
	var ys := [2.05, 2.05, 2.05, 2.05]
	for open: Array in [[0, 0, 0, 0], [1, 0, 0, 0], [0, 1, 1, 0], [1, 1, 1, 0], [1, 1, 1, 1], [1, 0, 1, 0]]:
		var mb := MeshBuilder.new()
		SandEdge.piece(mb, "p", w, ys, PackedByteArray(open), ground)
		var M := measure(mb)
		var n: int = open.count(1)
		ok("%s: the paving keeps its size" % [open], absf(M["in"] - 6.0) < 0.01)
		ok("%s: a strip outside open edges only" % [open], (M["out"] > 0.0) == (n > 0) and M["out"] <= n * 4.0 * wide * 1.3)
		ok("%s: no sand without an open edge" % [open], n > 0 or M.most == 0.0)
		ok("%s: the strip comes down to the ground" % [open], M.high <= 2.0501 and (n == 0 or absf(M.low - 2.0 - float(E.over)) < 0.001))
		var at_edge := true                                      # every corner of the paving on an open edge says 1, and the middle of a wide one says 0 or less
		var s: Dictionary = mb.surf.p
		for i in s.v.size():
			var p := Vector2(s.v[i].x, s.v[i].z)
			if p.x > -0.001 and p.x < 3.001 and p.y > -0.001 and p.y < 2.001:
				for e in 4:
					if open[e] == 1 and Geometry2D.get_closest_point_to_segment(p, w[e], w[(e + 1) % 4]).distance_to(p) < 0.001 and maxf(s.uv[i].x, s.uv[i].y) < 0.999 and M.n <= 2 + n * 2:
						at_edge = false
		ok("%s: corners on an open edge are on the edge" % [open], at_edge)
	ok("level with the ground: no step", SandEdge.step_col(0.0) == Color.WHITE and is_equal_approx(SandEdge.step_col(0.2).g, 0.5) and SandEdge.step_col(3.0).g == 0.0)
	for up: float in [0.05, 0.3]:                                # the paving says how high it stands over the ground: no holes in the sand there
		var mh := MeshBuilder.new()
		SandEdge.piece(mh, "p", w, [2.0 + up, 2.0 + up, 2.0 + up, 2.0 + up], PackedByteArray([1, 0, 0, 0]), ground)
		var right := true
		for c1: Color in mh.surf.p.c:
			right = right and absf(c1.g - SandEdge.step_col(up).g) < 0.01
		ok("%.2f m over the ground: every part of it knows" % up, right)
	var ditch := MeshBuilder.new()                              # the ground lies as high as the paving further out, but 20 cm lower right beside it
	SandEdge.piece(ditch, "p", w, ys, PackedByteArray([1, 0, 0, 0]), func(q: Vector2) -> float: return 1.85 if q.y > -0.01 else 2.05)
	ok("a ditch right beside the stones counts as well", ditch.surf.p.c[0].g <= SandEdge.step_col(0.19).g)
	# a lane of 3 m width, ten pieces of half a metre, open on one side, with edging stones on the other, and its far end open
	var P := []
	var a := PackedByteArray()
	var b := PackedByteArray()
	for i in 10:
		P.append([i, "p", Vector2(i * 0.5, 0), Vector2(i * 0.5 + 0.5, 0), Vector2(0, 1), Vector2(0, 1), 2.0, 2.0, 0.0, 0.0, Vector3.UP])
		a.append(1)
		b.append(2)
	var mb := MeshBuilder.new()
	SandEdge.lane(mb, P, [a, b], [false, true], 1.5, ground)
	var M := measure(mb)
	ok("the lane keeps its size", absf(M["in"] - 15.0) < 0.01)
	ok("the strip lies along the open side and the open end", absf(M["out"] - (5.0 * wide + wide * wide * 0.5 + 3.0 * wide + wide * wide * 0.5)) < 0.02)
	var behind := 0.0
	var s: Dictionary = mb.surf.p
	for i in s.v.size():
		if s.v[i].z < -1.499 and s.v[i].x < 4.0 and s.v[i].x > 0.6:
			behind = maxf(behind, s.uv[i].x)
	ok("behind edging stones it counts as further in", absf(behind - float(E.kerbed)) < 0.001)
	var none := PackedByteArray()
	none.resize(10)
	mb = MeshBuilder.new()
	SandEdge.lane(mb, P, [none, none], [false, false], 1.5, ground)
	M = measure(mb)
	ok("a lane between houses: two triangles a piece, no sand", M.n == 20 and M.most == 0.0 and M["out"] == 0.0 and absf(M["in"] - 15.0) < 0.01)
	var again := MeshBuilder.new()
	SandEdge.lane(again, P, [a, b], [false, true], 1.5, ground)
	ok("the same every time", hash(again.surf.p.v) == hash(s.v) and hash(again.surf.p.uv) == hash(s.uv))
	print("sand_edge_test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
