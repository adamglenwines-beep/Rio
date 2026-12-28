extends SceneTree
## X3 (plots, checks and cliffs run): the real plants of the hills (scripts/hill_plants.gd): never more of them than of the old clumps, the same ones
## every time, on the same kind of ground, none on a lane, in a building or in the air; and shapes that get simpler with distance and can bend one day.
##   godot --headless --path godot -s tests/hill_plants_test.gd
var fails := 0
var checks := 0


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
	ok(HillPlants.on(), "on when the game starts")
	_data()
	_shapes()
	var cover := GroundCover.new()
	cover.cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/ground.json"))
	cover._ready()
	var f := PlotField.new()
	f.plots = Plots.new()
	cover.field = f
	for s in Island.isles:
		await _places(cover, (s.at as Vector2).snapped(Vector2(32, 32)), str(s.name))
	await _boulders(cover)
	await _town(cover)
	f.plots = null
	f.free()
	cover.free()
	print("hill_plants_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## Every name in the lists is a kind that can be drawn.
func _data() -> void:
	var W: Dictionary = HillPlants.C().which
	for sort in ["bush", "scrub", "weed", "tuft"]:
		for what in W[sort]:
			var K := HillPlants.kind(what)
			ok(not K.is_empty(), "%s: %s is one of the kinds" % [sort, what])
			ok(not K.has("as") or HillPlants.kind(K.as).has("make"), "%s is drawn as a kind with a shape of its own" % what)
	for what in HillPlants.C().how_many.company.mix:
		ok(what == "own" or W.has(what), "company: %s is known" % what)


func _shapes() -> void:
	var all := HillPlants.shapes()
	for kind in all:
		var K := HillPlants.kind(kind)
		ok(all[kind].size() == int(K.shapes), "%s: %d shapes" % [kind, int(K.shapes)])
		for m: ArrayMesh in all[kind]:
			var a := m.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var e: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
			var near: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var n := near.size()
			ok(n > 0 and n / 3 < 600, "%s: %d triangles close by" % [kind, n / 3])
			var lods: Array = RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", [])
			var last := n
			for l in lods:                                    # each simpler copy has fewer of them
				var size: int = (l.index_data as PackedByteArray).size() / (2 if v.size() < 65536 else 4)
				ok(size < last, "%s: a simpler copy has fewer (%d of %d)" % [kind, size / 3, last / 3])
				last = size
			ok(lods.size() >= 1, "%s has a simpler copy for far away" % kind)
			var foot := 0
			var wide := 0.0
			for i in near:
				ok(e[i].x >= 0.0 and e[i].x <= 1.0, "%s: how far it may bend" % kind) if e[i].x < 0.0 or e[i].x > 1.0 else null
				foot += 1 if v[i].y <= 0.0 and e[i].x > 0.05 else 0
				wide = maxf(wide, Vector2(v[i].x, v[i].z).length())
			ok(foot == 0, "%s: what is in the ground does not bend (%d corners)" % [kind, foot])
			ok(wide < 1.6, "%s: %.2f m wide at size 1" % [kind, wide])


func _places(cover: GroundCover, mid: Vector2, nm: String) -> void:
	await cover._candidates(mid, 0)
	var old: Array = cover._cand
	var new: Array = await HillPlants.places(old, cover)
	var again: Array = await HillPlants.places(old, cover)
	ok(new.size() > 1000, "%s: plants there (%d)" % [nm, new.size()])
	ok(new.size() <= old.size(), "%s: never more than before (%d, before %d)" % [nm, new.size(), old.size()])
	# (the straw-coloured tufts show more than the thin ones before them: nearly half of their places stay bare, so that they do not look like dots)
	ok(new.size() > old.size() * 0.7, "%s: about as many as before (%d, before %d)" % [nm, new.size(), old.size()])
	ok(str(new) == str(again), "%s: the same plants every time" % nm)
	ok(old.filter(func(c): return c[2] == "stone") == new.filter(func(c): return c[2] == "stone"), "%s: the stones stay as they were" % nm)
	var at := {}
	for c in old:
		at[c[0]] = c[2]
	var bushes := old.filter(func(c): return c[2] == "bush").size()
	var kept := 0
	var agaves := 0
	var hang := 0
	var bad := 0
	var by := {}
	for c in new:
		if c[2] == "stone":
			continue
		by[c[2]] = int(by.get(c[2], 0)) + 1
		var h := DrawnGround.at(c[0]).x
		hang += 1 if absf(float(c[1]) - h) > 0.05 else 0
		if at.get(c[0]) == "bush":
			kept += 1
			agaves += 1 if c[2] == "agave" else 0
		elif not at.has(c[0]):                                # company
			bad += 0 if cover.suits(c[0]) else 1
		ok((c[5] as Basis).y.normalized().y > 0.8, "%s: a %s does not lie on its side" % [nm, c[2]]) if (c[5] as Basis).y.normalized().y <= 0.8 else null
	ok(hang == 0, "%s: none in the air (%d)" % [nm, hang])
	ok(bad == 0, "%s: company only where a plant can grow (%d)" % [nm, bad])
	ok(bushes == 0 or absf(kept / float(bushes) - 0.55) < 0.06, "%s: near half of the bush places stay empty (%d of %d taken)" % [nm, kept, bushes])
	ok(kept < 300 or absf(agaves / float(kept) - 0.05) < 0.03, "%s: an agave now and then (%d of %d)" % [nm, agaves, kept])
	ok(HillPlants.shapes().keys().all(func(k): return by.has(k)), "%s: every kind grows there (%s)" % [nm, str(by)])
	cover._cand = []


## Boulders at a wall's end, made up, over the tenth agave, the tenth thyme and the tenth stone: what grew in them is gone, a bush or an agave with its leaves
## in them too; stones and all others stay.
func _boulders(cover: GroundCover) -> void:
	TerraceWalls.boulders = {}
	await cover._candidates(Vector2(96, -32), 0)
	var free = await HillPlants.places(cover._cand, cover)
	var rocks := PackedVector3Array()
	for what in ["agave", "thyme", "stone"]:
		var p: Vector2 = free.filter(func(c): return c[2] == what)[9][0]
		rocks.append(Vector3(p.x + 0.3, 1.1, p.y))
	TerraceWalls.boulders = {Vector2.ZERO: rocks}
	var left = await HillPlants.places(cover._cand, cover)
	TerraceWalls.boulders = {}
	var off := func(c) -> float:                               # how far a plant's middle is from the nearest boulder's edge
		var d := INF
		for r in rocks:
			d = minf(d, Vector2(r.x, r.z).distance_to(c[0]) - r.y)
		return d
	var plant := func(c) -> bool: return c[2] is String and c[2] != "stone"
	ok(left.filter(plant).all(func(c): return off.call(c) >= 0.0), "none grows inside a boulder")
	ok(left.filter(func(c): return c[2] == "agave").all(func(c): return off.call(c) >= 0.4 * 0.9 * float(c[3]) - 0.01), "no agave's leaves in one")
	ok(left.size() < free.size() and left.size() > free.size() - 30, "the others stay (%d of %d)" % [left.size(), free.size()])
	ok(left.size() - left.filter(plant).size() == free.size() - free.filter(plant).size(), "and all stones")
	ok(free.filter(plant).filter(func(c): return off.call(c) > 1.0).size() == left.filter(plant).filter(func(c): return off.call(c) > 1.0).size(), "a metre off none is missing")


## With something built: a lane's trodden ground, a mill and a pier, made up. No plant, nor its foot, stands on them, and those far away are not touched.
func _town(cover: GroundCover) -> void:
	var r := PlotField.maps_rect()
	cover._cell = 1.0
	cover._lo = r.position
	cover._cells = int(r.size.x)
	cover._cells_z = int(r.size.y)
	cover._wear = PackedByteArray()
	cover._wear.resize(cover._cells * cover._cells_z)
	Cliffs._works = PackedByteArray()
	Cliffs._works.resize(int(r.size.x) * int(r.size.y) * 2)
	DrawnGround.town(cover)
	await cover._candidates(Vector2(96, -32), 0)
	var list: Array = (await HillPlants.places(cover._cand, cover)).filter(func(c): return c.size() > 10)
	cover._know_built()
	var free := _stand(cover, list)
	var spot := func(p: Vector2) -> Vector2i: return Vector2i(PlotField.map_spot(p) - r.position)
	var lane := Rect2(40, -60, 40, 5)                         # a lane 5 m wide across the hill, a building beside it
	var mill := Rect2(60, -30, 8, 8)
	for x in range(39, 81):                                    # trodden, and a metre of worn ground beside it, as _paint_wear gives every real lane (lane_reach)
		for z in range(-61, -54):
			var q: Vector2i = spot.call(Vector2(x + 0.5, z + 0.5))
			cover._wear[q.y * cover._cells + q.x] = 255 if lane.has_point(Vector2(x + 0.5, z + 0.5)) else 90
	for x in range(60, 68):
		for z in range(-30, -22):
			var q: Vector2i = spot.call(Vector2(x + 0.5, z + 0.5))
			Cliffs._works[(q.y * int(r.size.x) + q.x) * 2 + 1] = 255
	Cliffs._works_key += 1
	DrawnGround.town(cover)
	cover._know_built()
	var built := _stand(cover, list)
	var on := 0
	for p: Vector2 in built:
		on += 1 if lane.has_point(p) or mill.has_point(p) else 0
	var were := free.keys().filter(func(p): return lane.has_point(p) or mill.has_point(p)).size()
	ok(were > 5, "plants grew where the town comes (%d)" % were)
	ok(on == 0, "none left on the lane or in the mill (%d)" % on)
	var far := free.keys().filter(func(p): return not lane.grow(4.0).has_point(p) and not mill.grow(4.0).has_point(p))
	ok(far.all(func(p): return built.has(p) and is_equal_approx(built[p], free[p])), "all others stand as they stood (%d)" % far.size())
	var wide := 0
	for c in list:
		if c[11] > 0.45 and lane.grow(0.25).has_point(c[0]) and built.has(c[0]):
			wide += 1
	ok(wide == 0, "none with half its leaves over the lane (%d)" % wide)


## Those that stand: place -> size.
func _stand(cover: GroundCover, list: Array) -> Dictionary:
	var out := {}
	for c in list:
		var g := {}
		cover._real_one(c, g)
		for k in g:
			out[c[0]] = (g[k][0] as Transform3D).basis.x.length()
	return out
