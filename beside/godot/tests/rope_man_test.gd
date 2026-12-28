extends SceneTree
## O3: the man of the gozzo in his new clothes, for his rowing, his net and his hauling (scripts/rope_man.gd, kit/props/gozzo/row_bones.res, net_bones.res, haul_bones.res; the toss: tests/toss_bones_test.gd).
## His movements were not to change: his face, hands and arms and the ground under his feet are compared with the man before (rope_man_was.json). And his clothes: no leg pressed flat, closed at boot, belt,
## sleeve and neck, no jump where two pieces of a movement meet. Limits: data/toss.json bones.others. Run from the repo root:
##   godot --headless --path godot -s tests/rope_man_test.gd

var failed := 0
var checks := 0
var P := {}
var one := [{}, {}]                                              # of each surface: point -> a corner that lies there
var rest := [PackedVector3Array(), PackedVector3Array()]


func ok(good: bool, what: String) -> void:
	checks += 1
	if not good:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/toss.json")).bones.others
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/rope_man_was.json"))
	for n: String in ["row", "net", "haul"]:
		P = RopeMan.read(n + "_bones", n, "bones_haul" if n == "haul" else "bones_rower")
		for s in 2:
			var A := (P.mesh as ArrayMesh).surface_get_arrays(s)
			rest[s] = A[Mesh.ARRAY_VERTEX]
			one[s] = {}
			var good := true
			for i in rest[s].size():
				one[s][int(P.folds[s].point[i])] = i
				var sum := 0
				for k in 4:
					sum += A[Mesh.ARRAY_CUSTOM1][i * 4 + k]
					good = good and A[Mesh.ARRAY_CUSTOM0][i * 4 + k] < int(P.bone_count)
				good = good and sum == 255
			ok(good, "%s: every corner hangs on bones there are, and its shares are 255 parts of 255" % n)
		ok((P.mesh as ArrayMesh).get_surface_count() == 2 and P.times.size() == int(P.rows), "%s: him and his clothes, a second for each row" % n)
		var end := 0
		for c: String in P.clips:
			ok(int(P.clips[c][0]) == end, "%s: %s follows on the piece before" % [n, c])
			end += int(P.clips[c][1])
		ok(end == int(P.rows), "%s: the pieces are all the rows" % n)
		var tris := 0
		for s in 2:
			tris += (P.mesh as ArrayMesh).surface_get_array_index_len(s) / 3
		ok(tris <= int(L.triangles), "%s: not more than %s triangles (%d)" % [n, L.triangles, tris])
		_same(n, was[n], L.off[n])
		_clothes(n, L.clothes)
		_joins(n, L.joins)
	print("%d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)


## Which row he is at: c = a piece of the movement ("": the net, whose seconds run on), t = seconds into it.
func _row(n: String, c: String, t: float) -> float:
	if c == "":
		return RopeMan.row_at(P.times, t)
	if n == "row":
		return P.clips[c][0] + t * (int(P.clips[c][1]) - 1)       # (a stroke is told as a part of the whole)
	return RopeMan.row_at(P.times, t, int(P.clips[c][0]), int(P.clips[c][1]))


func _same(n: String, W: Dictionary, L: Dictionary) -> void:
	var pts := PackedInt32Array(W.points)
	var soles := PackedInt32Array(_part("sole_l") + _part("sole_r"))
	var off := {"head": PackedFloat32Array(), "hands": PackedFloat32Array()}
	var low := 0.0
	var at := ["", ""]
	for m: Array in W.moments:
		var r := _row(n, m[0], m[1])
		var v := RopeMan.corners(P, 0, r, pts)
		for i in v.size():
			var d := v[i].distance_to(Vector3(m[3 + i * 3], m[4 + i * 3], m[5 + i * 3]) / 10000.0) * 1000.0
			var g := "head" if i < 9 else "hands"
			if off[g].is_empty() or d > Array(off[g]).max():
				at[0] = at[0] if g == "head" else "%s %.2f" % [m[0], m[1]]
			off[g].append(d)
		var y := INF
		for q in RopeMan.corners(P, 1, r, soles):
			y = minf(y, q.y)
		if absf(y - float(m[2]) / 10000.0) * 1000.0 > absf(low):
			low = (y - float(m[2]) / 10000.0) * 1000.0
			at[1] = "%s %.2f" % [m[0], m[1]]
	for g: String in off:
		var l: PackedFloat32Array = off[g]
		l.sort()
		print("%s: his %s: largest %.1f mm from where they were, 95%% under %.1f, half under %.1f %s" % [n, g, l[-1], l[int(l.size() * 0.95)], l[l.size() / 2], at[0] if g == "hands" else ""])
		ok(l[-1] < float(L[g][0]) and l[int(l.size() * 0.95)] < float(L[g][1]), "%s: his %s are where they were (%s mm)" % [n, g, L[g]])
	print("%s: his soles at most %.1f mm higher or lower than they were (%s)" % [n, low, at[1]])
	ok(absf(low) < float(L.soles), "%s: his boots stand as high as his shoes did (%s mm)" % [n, L.soles])


## The rules of his clothes, at every fifth row.
func _clothes(n: String, L: Dictionary) -> void:
	var bands := {}                                               # his trousers in slices of 4 cm, each leg by itself
	for x: int in _part("trousers"):
		var v: Vector3 = rest[1][x]
		if v.y > 0.18 and v.y < 0.80:
			(bands.get_or_add([v.x > 0.0, int(round(v.y / 0.04))], []) as Array).append(x)
	var sets := {"hem": [_lowest("shirt", 0.004), _part("trousers").filter(func(x): return rest[1][x].y > 0.70), 1]}
	for q in ["l", "r"]:
		sets["cuff " + q] = [_lowest("cuff_" + q, 0.012), _part("upper_" + q), 1]
		var edge := _part("edge_" + q)
		var e := _mean(edge.map(func(x): return rest[1][x]))
		sets["sleeve " + q] = [edge, one[0].values().filter(func(x): return rest[0][x].distance_to(e) < 0.14), 0]
	sets.neck = [_part("neckband"), one[0].values().filter(func(x): return rest[0][x].y > 1.35 and rest[0][x].y < 1.56 and absf(rest[0][x].x) < 0.13), 0]
	var thick := {}
	var thin := [INF, 0]
	var gap := {}
	for row in [-1] + range(0, int(P.rows), 5):
		var mid := {}
		var now := {}
		for b in bands:
			now[b] = Array(RopeMan.corners(P, 1, row, PackedInt32Array(bands[b]))) if row >= 0 else (bands[b] as Array).map(func(x): return rest[1][x])
			mid[b] = _mean(now[b])
		for b in bands:
			var over := [b[0], b[1] + 1]
			var under := [b[0], b[1] - 1]
			if not bands.has(over) or not bands.has(under):
				continue
			var a := _thick(now[b], (mid[over] - mid[under]).normalized())
			if row < 0:
				thick[b] = a
			elif a / thick[b] < thin[0]:
				thin = [a / thick[b], row]
		if row < 0:
			continue
		for k: String in sets:
			var to := RopeMan.corners(P, sets[k][2], row, PackedInt32Array(sets[k][1]))
			for v in RopeMan.corners(P, 1, row, PackedInt32Array(sets[k][0])):
				var d := INF
				for t in to:
					d = minf(d, v.distance_squared_to(t))
				if sqrt(d) * 1000.0 > gap.get(k, [0.0])[0]:
					gap[k] = [sqrt(d) * 1000.0, row]
	print("%s: a leg is never under %.2f of its thickness (row %d); farthest apart, mm: %s" % [n, thin[0], thin[1], ", ".join(gap.keys().map(func(k): return "%s %.0f (row %d)" % [k, gap[k][0], gap[k][1]]))])
	var least := float(L.get("thin_" + n, L.thin))
	ok(thin[0] > least, "%s: no leg is pressed flat (%s)" % [n, least])
	for k: String in sets:
		ok(gap.has(k) and gap[k][0] < float(L[k.get_slice(" ", 0)]), "%s, %s: closed at every moment (%s mm)" % [n, k, L[k.get_slice(" ", 0)]])


## Where one piece of a movement goes over into another the clothes do not jump.
func _joins(n: String, most: float) -> void:
	var first := func(c: String) -> int: return P.clips[c][0]
	var last := func(c: String) -> int: return int(P.clips[c][0]) + int(P.clips[c][1]) - 1
	var J := []
	match n:
		"row": J = [["stroke", "stroke"]]
		"net": J = [["up", "cast"], ["cast", "cast"], ["cast", "down"], ["down", "oars"]]
		"haul": J = [["in", "loop"], ["loop", "loop"], ["loop", "endR"], ["loop", "endL"], ["dawnR", "push"], ["dawnL", "push"], ["push", "push"], ["push", "out"], ["carry", "carry"], ["stroll", "stroll"], ["crank", "crank"]]
	for s in 2:
		var some := PackedInt32Array(range(0, rest[s].size(), 23 if s else 11))
		for j: Array in J:
			var a := RopeMan.corners(P, s, last.call(j[0]), some)
			var b := RopeMan.corners(P, s, first.call(j[1]), some)
			var step := (_mean(Array(b)) - _mean(Array(a))) if n == "haul" else Vector3.ZERO     # (each heave begins where the one before has brought him)
			var d := 0.0
			for i in a.size():
				d = maxf(d, (a[i] + step).distance_to(b[i]) * 1000.0)
			if d > most * 0.6:
				print("%s: %s to %s: %s %.1f mm" % [n, j[0], j[1], "clothes" if s else "he", d])
			ok(d < most, "%s: no jump from %s to %s (%.1f mm)" % [n, j[0], j[1], d])


func _part(what: String) -> Array:
	for p: Array in P.folds[1].parts:
		if p[0] == what:
			return range(int(p[1]), int(p[1]) + int(p[2])).filter(func(x): return one[1].has(x)).map(func(x): return one[1][x])
	ok(false, "there is a piece %s" % what)
	return []


func _lowest(what: String, within: float) -> Array:
	var l := _part(what)
	var y: float = l.reduce(func(s, x): return minf(s, rest[1][x].y), INF)
	return l.filter(func(x): return rest[1][x].y < y + within)


func _mean(l: Array) -> Vector3:
	return l.reduce(func(s, x): return s + x, Vector3.ZERO) / maxi(1, l.size())


## How thick a slice of a leg is (tests/toss_bones_test.gd): the thinnest of 13 sides, for a flat leg is still wide.
func _thick(l: Array, on: Vector3) -> float:
	var mid := _mean(l)
	var a := on.cross(Vector3.RIGHT if absf(on.x) < 0.8 else Vector3.BACK).normalized()
	var least := INF
	for k in 13:
		var way := a.rotated(on, PI * k / 13.0)
		var sum := 0.0
		for v: Vector3 in l:
			sum += absf((v - mid).dot(way))
		least = minf(least, sum / l.size())
	return least
