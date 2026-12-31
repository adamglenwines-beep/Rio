extends SceneTree
## NEIGH1, the look: boats go round the neighbour's rock, the rules know nothing of it, and it lies clear of the resources and in the opening view's reach.
var bad := 0
var checks := 0
func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	checks += 1
	bad += 0 if c else 1
func _init() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	NeighbourTown.ready()
	ok(bool(NeighbourTown.cfg.on), "it is on when the game is first opened")
	NeighbourTown.cfg.on = false
	ok(not NeighbourTown.on(), "switched off, there is no neighbour")
	NeighbourTown.cfg.on = true
	ok(NeighbourTown.on(), "the neighbour is there on Capraia")
	Quality.ready()
	ok(Quality.cfg.settings.neighbour.choices.now["do"].on and not Quality.cfg.settings.neighbour.choices.off["do"].on and "neighbour" in Quality.cfg.order and "neighbour" in Quality.cfg.aside, "the graphics page has its switch, on at first, and no level touches it")
	var c := NeighbourTown.at()
	ok(PlotField.height(c.x, c.y) < -3.0 and Island.which(c.x, c.y) != -2, "to the game's rules its place is still open sea (%.1f m)" % PlotField.height(c.x, c.y))
	ok(NeighbourTown.floor_at(c.x, c.y) > 0.0, "to a boat's course it is land")
	for r in Island.resources("", 0):
		var d: float = (r.at as Vector2).distance_to(c) - float(r.radius)
		if d < 60.0:
			print("     %s: its edge is %.1f m from the middle of the rock" % [r.kind, d])
			ok(d > 30.0, "the %s lies clear of the rock" % r.kind)
	var s: Dictionary = Island.isles[0]
	SeaLanes.setup(NeighbourTown.floor_at, Rect2((s.at as Vector2) - Vector2.ONE * float(s.half), Vector2.ONE * float(s.half) * 2.0))
	for dir in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1).normalized(), Vector2(1, -1).normalized()]:
		var p := SeaLanes.path(c - dir * 48.0, c + dir * 48.0)
		var near := 1e9
		for i in p.size() - 1:
			near = minf(near, Geometry2D.get_closest_point_to_segment(c, p[i], p[i + 1]).distance_to(c))
		ok(p.size() > 2 and near >= float(NeighbourTown.cfg.round) - 1.0, "a course across it goes round (nearest %.1f m, %d points)" % [near, p.size()])
	UnknownSea.reset()
	Chart.reset(str(Island.isles[0].name))
	for k in 8:
		var q := c + Vector2.from_angle(TAU * k / 8.0) * 38.0
		if k == 0:
			UnknownSea.open_charted()
		ok(UnknownSea.left_at(q) == 0, "no cover of the unknown sea lies on the rock's side %d" % k)
	print("Neighbour tests: %d checks, %d failed" % [checks, bad])
	quit(1 if bad else 0)
