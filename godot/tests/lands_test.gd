extends SceneTree
## CT1: another land to begin a game on (scripts/lands.gd, data/lands.json): the ground of Vernazza in Capraia's place, and Capraia as it always was.
##   godot --headless --path godot -s tests/lands_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	Lands.ready()
	ok(Lands.home == "capraia" and not Lands.other(), "a game stands on Capraia when nothing else is asked for")
	Island.ready()
	ok(Island.isles.map(func(s): return str(s.name)) == ["capraia", "giannutri", "palmaria", "gorgona"] and str(Island.sea.home) == "capraia", "with its three islands, in their order")
	Households.ready()
	ok(not (Households.cfg.springs.island as Array).is_empty(), "and its own springs")
	ok(Lands.others().map(func(o): return o[0]) == ["vernazza"], "the Menu offers the other land: %s" % str(Lands.others()))
	var w := Lands.start_words("vernazza", "7")
	ok("--land=vernazza" in w and "--open=7" in w and w.find("--") < w.find("--land=vernazza"), "what the game is opened again with: %s" % str(w))
	ok(Array(Lands.start_words("vernazza", "", GameStart.card("hard"))).has("--begin=hard") and not Array(w).any(func(a): return str(a).begins_with("--begin")), "START1: a new game there begins as it was chosen")
	ok(not Array(Lands.start_words("capraia")).any(func(a): return str(a).begins_with("--land")), "and for Capraia nothing is asked for")

	Lands.home = "vernazza"
	Island.reset()
	Households.cfg = {}
	Households.ready()
	Island.ready()
	ok(Island.isles.map(func(s): return str(s.name)) == ["vernazza", "giannutri", "palmaria", "gorgona"] and Island.isles[0].at == Vector2.ZERO, "on the other land: Vernazza where Capraia lies, the three others round it")
	ok((Households.cfg.springs.island as Array).is_empty() and Island.springs(0).size() == 3, "its springs are its own, not Capraia's")
	for i in range(1, 4):
		var o: Dictionary = Island.isles[i]
		var gap := maxf(absf(o.at.x), absf(o.at.y)) - float(o.half) - Island.half
		ok(gap > 2.0 * float(Island.sea.shore_margin), "%d m of sea between its square and %s's" % [int(gap), str(o.name)])
	for q in Island.springs(0):
		ok(Island.parts(q.x, q.y).x > 1.5 and Island.coast(q.x, q.y) > 15.0, "the spring at %s is on land" % str(q))
	# the lie of the land: what everybody knows of the real place
	var h := func(x: float, z: float) -> float: return Island.parts(x, z).x
	ok(h.call(-120, 45) < -1.0, "water in the harbour")
	ok(h.call(-60, 72) > 3.0 and h.call(-60, 72) < 7.0 and h.call(20, 101) < 11.0, "the low ground behind it, and the main street's valley")
	ok(h.call(-122, 118) > 28.0 and Island.coast(-122, 118) > 15.0, "the castle's rock on the seaward side: %.0f m" % h.call(-122, 118))
	ok(h.call(0, 40) > 30.0 and h.call(150, 60) > 25.0, "steep ground on both sides of the valley")
	Haul.ready()
	var sp := Island.springs(0)
	for i in [1, 2]:
		ok(not is_inf(Haul.land_effort(sp[0], sp[i], h)), "one can walk from the harbour up the valley to the spring at %s" % str(sp[i]))
	# boats get out of the harbour to every other island
	PlotField.land = "island"
	PlotField.hill = true
	PlotField.keep_heights = false
	var all := Rect2()
	for s in Island.isles:
		var sq := Rect2((s.at as Vector2) - Vector2.ONE * float(s.half), Vector2.ONE * float(s.half) * 2.0)
		all = sq if all.size == Vector2.ZERO else all.merge(sq)
	SeaLanes.setup(func(x: float, z: float) -> float: return PlotField.height(x, z), all)
	var harbour := Vector2(-112, 50)
	for t in Island.sites():
		if int(t.isle) == 0:
			continue
		var p: PackedVector2Array = SeaLanes.path(harbour, t.at)
		ok(p.size() > 1 and SeaLanes.crosses_land(p, 12.0) == null, "a boat's way from the harbour to %s: %d m" % [str(t.label), int(SeaLanes.length(p))])
	SeaLanes._h = Callable()
	print("Lands tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
