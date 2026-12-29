extends SceneTree
## Tool stops (29 Dec 2026): the outline of a piazza round a spring is remembered and made ahead on another processor: it must be the very one that making it there and then gives, with and without terraces of the player's near.
##   godot --headless --path godot -s tests/spring_shapes_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _long(q: Vector2) -> PackedVector2Array:
	return PiazzaShape.make(q, PI * pow(float(Towns.cfg.piazza_radius), 2.0), func(x, z): return PlotField.height_raw(x, z), Towns.cfg.natural_piazza)


func _init() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	Towns.ready()
	Terraces.ready()
	var S: Array = Island.springs()
	ok(S.size() >= 5, "there are springs to try (%d)" % S.size())
	var same := func() -> int: return S.filter(func(q): return PiazzaShape.at_spring(q) == _long(q)).size()
	ok(same.call() == S.size(), "remembered: the same outline")
	PiazzaShape._springs = {}
	PiazzaShape.ahead(S)
	ok(PiazzaShape.at_spring(S[0]) == _long(S[0]), "asked for while another processor is at it: the same")
	while not PiazzaShape.ahead(S):
		OS.delay_msec(5)
	ok(PiazzaShape._springs.size() >= S.size() and same.call() == S.size(), "made ahead: the same")
	var a := PiazzaShape.at_spring(S[0])
	a.append(Vector2.ZERO)
	ok(PiazzaShape.at_spring(S[0]) == _long(S[0]), "what is handed out can be changed without harm")
	# the ground raised by a terrace near one of them (as Terraces.cells holds it)
	var i := Island.which(S[0].x, S[0].y)
	var I: Dictionary = Island.isles[i]
	var c: Vector2 = S[0] - (I.at as Vector2) + Vector2(float(I.half), float(I.half))
	var y := PlotField.height_raw(S[0].x, S[0].y)
	var grid := {}
	for z in range(int(c.y) + 2, int(c.y) + 9):
		for x in range(int(c.x) - 6, int(c.x) + 7):
			grid[z * int(I.n) + x] = [[y - 4.0, Vector4.ONE, 0.0, y + 9.0]]
	Terraces.cells = {i: grid}
	Terraces._box = Rect2(-1e6, -1e6, 2e6, 2e6)
	Terraces.some = true
	Terraces.turn += 1
	ok(Terraces.built_near(S[0], 20.0) and not Terraces.built_near(S[0] + Vector2(300, 300), 20.0), "a wall near is seen")
	ok(PiazzaShape.at_spring(S[0]) == _long(S[0]) and _long(S[0]) != PiazzaShape._springs[PiazzaShape._springs.keys()[0]], "with a terrace near: as the ground is now, another outline than before")
	ok(same.call() == S.size(), "and all the others as they were")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
