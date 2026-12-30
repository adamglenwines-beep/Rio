extends SceneTree
## FOG1: what of the sea has been seen, and that nothing tells where an island lies before a boat has been there.
<<<<<<< HEAD
##   godot --headless --path godot --script res://tests/unknown_sea_test.gd [-- --land=vernazza|manarola|riomaggiore]
=======
##   godot --headless --path godot --script res://tests/unknown_sea_test.gd
>>>>>>> origin/godot-v1

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func begin() -> void:
<<<<<<< HEAD
	Chart.reset(Lands.home)
=======
	Chart.reset("capraia")
>>>>>>> origin/godot-v1
	UnknownSea.reset()
	UnknownSea.open_charted()


func _initialize() -> void:
	PlotField.land = "island"
	Island.ready()
	Chart.ready()
	Chart.on = true
	StoneRun.ready()
	begin()
	ok(UnknownSea.on(), "on at first")
	var others := range(1, Island.isles.size()).map(func(i): return str(Island.isles[i].name))
	ok(others.size() >= 3, "there are islands to find")
	ok(UnknownSea.seen_at(Vector2.ZERO), "the home island is seen")
	for k in 48:                                                # the home waters all round
		var d := Vector2.from_angle(TAU * k / 48.0)
		ok(UnknownSea.seen_at(d * (UnknownSea.reach(0, d) + 100.0)), "home water is open, %d" % k)
<<<<<<< HEAD
	var H: Dictionary = Island.isles[0]                         # CT2: all of its ground is seen, a made-up back as well, and the water before every bit of its coast
	var dry := 0
	var hid := 0
	var most := 0
	for z in range(-int(H.half), int(H.half) + 1, 4):
		for x in range(-int(H.half), int(H.half) + 1, 4):
			var p: Vector2 = H.at + Vector2(x, z)
			if Island.coast(p.x, p.y) > -60.0:
				dry += 1
				hid += int(UnknownSea.left_at(p) > 0)
				most = maxi(most, UnknownSea.left_at(p))
	ok(dry > 1000 and hid == 0, "%s and 60 m of water round it are open: %d of %d spots are not (at most %d of 255)" % [H.name, hid, dry, most])
	for q in UnknownSea.cfg.words.at:
		var p := Vector2(q[0], q[1])
		ok(UnknownSea.dark_round(p, 70.0) and Island.which_at(p) < 0, "Terra incognita lies on free unknown sea, %s" % p)
=======
>>>>>>> origin/godot-v1
	for i in range(1, Island.isles.size()):
		var s: Dictionary = Island.isles[i]
		ok(not UnknownSea.shows(str(s.name)), "%s is not drawn" % s.name)
		for k in 25:                                            # the whole of its ground is covered, not only its middle
			var p: Vector2 = s.at + Vector2((k % 5) - 2, floori(k / 5.0) - 2) * float(s.half) * 0.48
			ok(UnknownSea.left_at(p) == 255, "%s lies under the cover, %s" % [s.name, p])
			ok(UnknownSea.ground(p.x, p.y) < 0.0, "the camera does not rise over %s" % s.name)
			ok(not UnknownSea.sailed(p), "nothing is built on %s" % s.name)
		var w := UnknownSea.called(str(s.name))
		ok(not w.to_lower().contains(str(s.name)) and w.begins_with("the "), "%s has no name yet: %s" % [s.name, w])
	print("  called: ", others.map(func(n): return "%s = %s" % [n, UnknownSea.called(n)]))
	# a boat to the first of them
	var to: Dictionary = Island.isles[1]
<<<<<<< HEAD
	var out := (to.at as Vector2).normalized()
	var a := out * (UnknownSea.reach(0, out) + 90.0)            # (from the edge of the home waters, on whichever land)
	var b: Vector2 = to.at + (a - to.at).normalized() * float(to.half)
	var t := Chart.send(0, str(to.name), "gozzo", 100.0, a, b)
	var way := PackedVector2Array([a, b])
	t.gone = 30.0                                                # (the larger lands reach further out: less than half the way, or its own coast is in sight)
	var half: Vector2 = Chart.at(t).at
	ok(not UnknownSea.seen_at(a.lerp(b, 0.45)) , "ahead it is covered")
	for k in 31:
		t.gone = float(k)
		UnknownSea.look_from(Chart.at(t).at)
	ok(UnknownSea.seen_at(half) and UnknownSea.seen_at(a.lerp(b, 0.15)), "the way behind the boat stays open")
=======
	var a := Vector2.from_angle((to.at as Vector2).angle()) * 180.0
	var b: Vector2 = to.at + (a - to.at).normalized() * float(to.half)
	var t := Chart.send(0, str(to.name), "gozzo", 100.0, a, b)
	var way := PackedVector2Array([a, b])
	t.gone = 50.0
	var half: Vector2 = Chart.at(t).at
	ok(not UnknownSea.seen_at(a.lerp(b, 0.45)) , "ahead it is covered")
	for k in 51:
		t.gone = float(k)
		UnknownSea.look_from(Chart.at(t).at)
	ok(UnknownSea.seen_at(half) and UnknownSea.seen_at(a.lerp(b, 0.25)), "the way behind the boat stays open")
>>>>>>> origin/godot-v1
	ok(UnknownSea.left_at(b) == 255 and not UnknownSea.shows(str(to.name)), "the way ahead does not")
	var told := UnknownSea.told_way(t, way)
	ok(told[-1].distance_to(half) < 0.5 and SeaLanes.length(told) < SeaLanes.length(way) * 0.6, "the drawn course ends at the boat (%s, %s)" % [told[-1].distance_to(half), SeaLanes.length(told) / SeaLanes.length(way)])
	var kept := UnknownSea.to_save()                            # saved and loaded
	var cover := UnknownSea.cover.duplicate()
<<<<<<< HEAD
	var was := UnknownSea.left_at(half)
	UnknownSea.reset()
	ok(UnknownSea.left_at(half) > was + 50, "a new game has seen nothing (%d, it was %d)" % [UnknownSea.left_at(half), was])
=======
	UnknownSea.reset()
	ok(not UnknownSea.seen_at(half), "a new game has seen nothing")
>>>>>>> origin/godot-v1
	UnknownSea.from_save(bytes_to_var(var_to_bytes(kept)))
	ok(UnknownSea.cover == cover, "what was seen is saved with the town")
	Chart.go(100.0)
	Chart.news()
	ok(Chart.known(str(to.name)), "the boat is there")
	ok(UnknownSea.open_charted() == [str(to.name)], "and the island opens")
	ok(UnknownSea.shows(str(to.name)) and UnknownSea.sailed(to.at) and UnknownSea.seen_at(to.at), "it is drawn")
	ok(not UnknownSea.called(str(to.name)).begins_with("the "), "it has its name: %s" % UnknownSea.called(str(to.name)))
	ok(UnknownSea.left_at(Island.isles[2].at) == 255, "the next one is still covered")
	ok(UnknownSea.open_charted() == [], "once only")
	for n in others:
		Chart.seen[n] = true
	UnknownSea.open_charted()
	ok(UnknownSea.all_known() and UnknownSea.left_at(Vector2(1300, 600)) == 0 and UnknownSea.left_at(Vector2(5000, 5000)) == 0, "all charted: no cover anywhere")
	# a town from before this
<<<<<<< HEAD
	Chart.reset(Lands.home)
=======
	Chart.reset("capraia")
>>>>>>> origin/godot-v1
	Chart.seen[str(to.name)] = true
	UnknownSea.from_save(null)
	ok(UnknownSea.open_charted() == [] and UnknownSea.seen_at(to.at) and UnknownSea.seen_at((to.at as Vector2) * 0.5), "an old save: its islands and a way there are open")
	StoneRun.set_on("fog", false)
	ok(UnknownSea.shows(others[1]) and UnknownSea.sailed(Vector2(1300, 600)) and UnknownSea.called(others[1]) != "", "the switch off: as before")
	StoneRun.set_on("fog", true)
	print("unknown sea test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
