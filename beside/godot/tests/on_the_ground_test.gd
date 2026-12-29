extends SceneTree
## D4 (plots, checks and cliffs run): DrawnGround says how high the ground is drawn. Held here against the very triangles the game draws
## (main.gd _island_tile: corners, colours), lowered as shaders/field.gdshader lowers them, at some thousands of spots on every island, with a made-up
## town: a lane and a trodden place across the cliffs, a dug-out yard, a building on land and a pier in the sea.
##   godot --headless --path godot -s tests/on_the_ground_test.gd

const SPOTS := 1500                      # on each island, and as many again beside its cliffs
var fails := 0
var checks := 0
var wear: Image
var cut: Image
var works: Image


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	PlotField.hill = true
	PlotField.land = "island"
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	Cliffs.S()
	var r := PlotField.maps_rect()
	wear = Image.create(int(r.size.x), int(r.size.y), false, Image.FORMAT_R8)
	cut = Image.create(int(r.size.x) * 4, int(r.size.y) * 4, false, Image.FORMAT_R8)
	works = Image.create(int(r.size.x), int(r.size.y), false, Image.FORMAT_RG8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var edges := {}                                           # island -> corners where the ground gives way
	for k in Island.isles.size():
		var s: Dictionary = Island.isles[k]
		var n: int = Island.n if k == 0 else int(s.n)
		var half: float = Island.half if k == 0 else float(s.half)
		var rock := Cliffs.rock_map(str(s.name), n)
		ok(rock.size() == 2 * n * n, "%s has a map of its cliffs" % s.name)
		edges[k] = PackedVector2Array()
		for i in n * n:
			if rock[n * n + i] > 25:
				edges[k].append(Vector2(i % n, i / n) - Vector2(half, half) + (s.at as Vector2))
		ok(edges[k].size() > 50, "%s: the ground gives way in places (%d)" % [s.name, edges[k].size()])
		# the made-up town: on a third of the cliffs
		for t in 60:
			var at := PlotField.map_spot(edges[k][rng.randi() % edges[k].size()]) - r.position
			var wide := rng.randi_range(1, 5)
			match t % 4:
				0, 1:
					for z in range(-wide, wide + 1):
						for x in range(-wide, wide + 1):
							_dot(wear, Vector2i(at) + Vector2i(x, z), Color(clampf(1.3 - Vector2(x, z).length() / wide, 0.0, 1.0), 0, 0))
				2:
					cut.fill_rect(Rect2i(Vector2i(at * 4.0), Vector2i(wide * 3, wide * 2)), Color(1, 0, 0))
				3:
					works.fill_rect(Rect2i(Vector2i(at), Vector2i(wide, wide)), Color(1, 0, 0) if t % 8 == 3 else Color(0, 1, 0))
	DrawnGround.maps(r, wear.get_data(), wear.get_width(), wear.get_height(), cut.get_data(), cut.get_width(), cut.get_height(), works.get_data(), works.get_width(), works.get_height())
	var main: Node = (load("res://scripts/main.gd") as GDScript).new()
	for way in [true, false]:                                 # with the cliffs, and without them (the ground then stands)
		DrawnGround.gives = way
		if not way:
			for k in DrawnGround._isles:
				DrawnGround._forget(DrawnGround._isles[k])
		for k in Island.isles.size():
			_isle(main, k, edges[k], rng, way, r)
	main.free()
	print("on_the_ground_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _dot(img: Image, at: Vector2i, c: Color) -> void:
	if at.x >= 0 and at.y >= 0 and at.x < img.get_width() and at.y < img.get_height() and img.get_pixelv(at).r < c.r:
		img.set_pixelv(at, c)


## shaders/cliff_gone.gdshaderinc, written out once more, plainly.
func _gone(p: Vector3, r: Rect2) -> float:
	var s := PlotField.map_spot(Vector2(p.x, p.z))
	if is_inf(s.x):
		return 0.0
	var worn := 0.0
	var dug := 0.0
	var c := float(Cliffs.S().look.clear)
	for o: Vector2 in [Vector2.ZERO, Vector2(c, -c), Vector2(c, c), Vector2(-c, -c), Vector2(-c, c)]:
		var uv := (s + o - r.position) / r.size
		worn = maxf(worn, _look(wear, uv).r)
		dug = maxf(dug, _look(cut, uv).r)
	var w := _look(works, (s - r.position) / r.size)
	dug = maxf(dug, maxf(w.g, w.r if p.y < 4.5 else 0.0) - 0.3)
	return maxf(smoothstep(0.12, 0.4, worn), 1.0 if dug >= 0.05 else 0.0)


func _look(img: Image, uv: Vector2) -> Color:
	var q := uv * Vector2(img.get_size()) - Vector2(0.5, 0.5)
	var f := q.floor()
	var c := func(x: float, y: float) -> Color:
		return img.get_pixel(clampi(int(x), 0, img.get_width() - 1), clampi(int(y), 0, img.get_height() - 1))
	return (c.call(f.x, f.y) as Color).lerp(c.call(f.x + 1, f.y), q.x - f.x).lerp((c.call(f.x, f.y + 1) as Color).lerp(c.call(f.x + 1, f.y + 1), q.x - f.x), q.y - f.y)


func _isle(main: Node, k: int, edges: PackedVector2Array, rng: RandomNumberGenerator, way: bool, r: Rect2) -> void:
	var s: Dictionary = Island.isles[k]
	var n: int = Island.n if k == 0 else int(s.n)
	var half: float = Island.half if k == 0 else float(s.half)
	var at: Vector2 = s.at
	var h: PackedFloat32Array = Island.h if k == 0 else s.h
	var tw: PackedFloat32Array = Island.tw if k == 0 else s.tw
	var parts := PackedVector3Array()
	var hf := PackedFloat32Array()
	for i in n * n:
		parts.append(Vector3(h[i], tw[i], 1.0))
		hf.append(PlotField.terraced(h[i], tw[i]))
	var rock := Cliffs.rock_map(str(s.name), n)
	# the spots, by the tile of 16 m they are on
	var tile := 16
	var by := {}
	for i in SPOTS * 2:
		var p := at + Vector2(rng.randf_range(-half, half), rng.randf_range(-half, half)) * 0.99
		if i >= SPOTS:
			p = edges[rng.randi() % edges.size()] + Vector2(rng.randf_range(-2.0, 2.0), rng.randf_range(-2.0, 2.0))
		var g := (p - at + Vector2(half, half)) / tile
		var t := Vector2i(clampi(int(g.x), 0, (n - 2) / tile), clampi(int(g.y), 0, (n - 2) / tile))
		if not by.has(t):
			by[t] = []
		by[t].append(p)
	var seen := 0
	var worst := 0.0
	var where := Vector2.ZERO
	var sunk := 0
	var stood := 0
	var steep_off := 0.0
	var turned := 0.0
	for t: Vector2i in by:
		var mesh: ArrayMesh = main._island_tile(hf, parts, n, half, at, t.x * tile, t.y * tile, mini(t.x * tile + tile, n - 1), mini(t.y * tile + tile, n - 1), 6.0, null, null, rock)
		if mesh == null:
			continue
		var tris := {}                                        # square metre -> its triangles
		for si in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var c = arr[Mesh.ARRAY_COLOR]
			var low := v.duplicate()
			if c != null and way:
				for i in v.size():
					if c[i].a < 0.998 and c[i].g > 0.5:
						low[i].y -= 24.0 * (1.0 - c[i].a) * (1.0 - _gone(v[i], r))
			if c != null and way and arr[Mesh.ARRAY_CUSTOM0] != null:      # which way the shader will say it faces: what the lowered corners say
				turned = maxf(turned, _facing(v, low, arr[Mesh.ARRAY_NORMAL], arr[Mesh.ARRAY_CUSTOM0], r, mini(tile, n - 1 - t.x * tile) + 1))
			var idx = arr[Mesh.ARRAY_INDEX]
			var count: int = v.size() if idx == null or idx.is_empty() else idx.size()
			for i in range(0, count, 3):
				var a := low[i if count == v.size() else idx[i]]
				var b := low[i + 1 if count == v.size() else idx[i + 1]]
				var d := low[i + 2 if count == v.size() else idx[i + 2]]
				var mid := (a + b + d) / 3.0
				var cell := Vector2i(floori(mid.x - at.x + half), floori(mid.z - at.y + half))
				if not tris.has(cell):
					tris[cell] = []
				tris[cell].append([a, b, d])
		for p: Vector2 in by[t]:
			var cell := Vector2i(floori(p.x - at.x + half), floori(p.y - at.y + half))
			var here := DrawnGround.at(p)
			for tri in tris.get(cell, []):
				var a: Vector3 = tri[0]
				var e := Vector2(tri[1].x - a.x, tri[1].z - a.z)
				var f := Vector2(tri[2].x - a.x, tri[2].z - a.z)
				var area := e.cross(f)
				if absf(area) < 1e-7:
					continue
				var q := p - Vector2(a.x, a.z)
				var wb := q.cross(f) / area
				var wc := e.cross(q) / area
				if minf(minf(wb, wc), 1.0 - wb - wc) < 0.002:    # (not on an edge itself, where two pieces meet)
					continue
				var y: float = a.y + (tri[1].y - a.y) * wb + (tri[2].y - a.y) * wc
				seen += 1
				if here.z > 0.3:
					sunk += 1
				elif DrawnGround.near_cliff(p, 0.0):
					stood += 1
				if absf(here.x - y) > worst:
					worst = absf(here.x - y)
					where = p
				var gx: float = ((tri[1].y - a.y) * f.y - (tri[2].y - a.y) * e.y) / area
				var gz: float = ((tri[2].y - a.y) * e.x - (tri[1].y - a.y) * f.x) / area
				if absf(area) > 0.9 and here.y < 20.0:
					steep_off = maxf(steep_off, absf(here.y - Vector2(gx, gz).length()))
				break
	ok(seen > SPOTS, "%s: %d spots lie on a drawn triangle" % [s.name, seen])
	ok(worst < 0.01, "%s: the height is that of the drawn ground (off by up to %.3f m, at %s)" % [s.name, worst, where])
	ok(steep_off < 0.05, "%s: and so is its steepness (off by up to %.3f)" % [s.name, steep_off])
	if way:
		ok(sunk > 200 and stood > 100, "%s: asked where the ground has given way (%d) and where the town makes it stand (%d)" % [s.name, sunk, stood])
		ok(turned < 0.02, "%s: the lowered ground faces the way it lies (off by up to %.3f)" % [s.name, turned])
	else:
		ok(sunk == 0, "%s: without the cliffs it gives way nowhere" % s.name)
	print("%s, %s: %d spots, %d where it has given way, %d where it might but stands; at most %.4f m off" % [s.name, "cliffs" if way else "no cliffs", seen, sunk, stood, worst])


## field.gdshader's new NORMAL, worked out from what a corner is told, against the lowered corners beside it. The most it is off.
func _facing(v: PackedVector3Array, low: PackedVector3Array, nrm: PackedVector3Array, by: PackedByteArray, r: Rect2, w: int) -> float:
	var out := 0.0
	for i in v.size():
		var x := i % w
		var z := i / w
		if x == 0 or z == 0 or x == w - 1 or z == v.size() / w - 1:
			continue
		var sea := 0.0
		for o in [0.0, 1.4, -1.4]:
			sea += _look(works, (PlotField.map_spot(Vector2(v[i].x, v[i].z)) + Vector2(o, o) - r.position) / r.size).r
		if v[i].y < 12.0 and sea > 0.0:
			continue                                          # (what stands in the sea moves only rock below 4.5 m, and a corner does not know its neighbours' own height)
		var to := nrm[i] * (2.0 / nrm[i].y)
		var side := [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 0, 1)]
		var d := []
		for j in 4:
			var g := by[i * 4 + j] / 255.0 * 24.0
			d.append(g * (1.0 - _gone(Vector3(v[i].x, v[i].y, v[i].z) + side[j], r)) if g > 0.0 else 0.0)
		var said := Vector3(to.x - d[0] + d[1], 2.0, to.z - d[2] + d[3]).normalized()
		var is_so := Vector3(low[i - 1].y - low[i + 1].y, 2.0, low[i - w].y - low[i + w].y).normalized()
		out = maxf(out, said.distance_to(is_so))
	return out
