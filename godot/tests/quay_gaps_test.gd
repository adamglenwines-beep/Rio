extends SceneTree
## KA4 (26 Dec 2026): small scraps of ground beside a quay are paved, a bank or an open piece of ground is not.
##   godot --headless --path . -s tests/quay_gaps_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func box(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)])


## things: [[outline, name], ...]; up: Vector2 -> height.
func world(things: Array, up: Callable) -> Dictionary:
	var each := things.map(func(t): return [t[0], t[1], Quay.box_of(t[0])])
	var rings := []
	for t in things:
		if not str(t[1]) in ["slipway", "pier"]:
			Quay.laid_on(rings, Geometry2D.offset_polygon(t[0], float(Quay.cfg.gaps.mouth) * 0.5, Geometry2D.JOIN_ROUND)[0])
	return {"ground": up, "walls": func(_box: Rect2) -> Dictionary: return {"rings": rings, "each": each},
		"stop": func(p: Vector2) -> String:
			for t in things:
				if Geometry2D.is_point_in_polygon(p, t[0]):
					return str(t[1])
			return ""}


func _init() -> void:
	Quay.ready()
	var deck := 1.2
	var flat := func(_p: Vector2) -> float: return 1.0
	var pts := [Vector2(0, 0), Vector2(20, 0)]
	var quay := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 6), Vector2(12, 6), Vector2(10, 3), Vector2(8, 6), Vector2(0, 6)])   # a V in its back: 6 m2
	var lane := box(-2, 6.02, 24, 3)
	var more := func(things: Array, up: Callable, poly := quay) -> float: return Quay.size(Quay.gaps_filled(poly, pts, deck, world(things, up))) - Quay.size(poly)
	var got: float = more.call([[lane, "lane"]], flat)
	ok(absf(got - 6.4) < 0.5, "a V between the paving and a lane is paved, up to the lane (%.2f m2)" % got)
	ok(float(more.call([[lane, "lane"]], func(_p: Vector2) -> float: return deck + 2.6)) > 6.0, "also where the ground in it stands 2.6 m over the deck")
	ok(float(more.call([[lane, "lane"]], func(_p: Vector2) -> float: return deck + 3.4)) == 0.0, "not where it stands 3.4 m over it: that is a bank")
	ok(float(more.call([[box(-2, 6.02, 24, 3), "house"]], func(_p: Vector2) -> float: return deck + 1.0)) == 0.0, "a house's wall is not dug bare")
	ok(float(more.call([[box(-2, 6.02, 24, 3), "house"]], flat)) > 6.0, "on level ground it is paved up to the house")
	ok(float(more.call([], flat)) == 0.0, "with nothing behind it nothing is paved")
	var deep := PackedVector2Array([Vector2(0, 0), Vector2(20, 0), Vector2(20, 9), Vector2(16, 9), Vector2(16, 3), Vector2(4, 3), Vector2(4, 9), Vector2(0, 9)])
	ok(float(more.call([[box(-2, 9.05, 24, 3), "lane"]], flat, deep)) < 0.6, "72 m2 of open ground stay, corners and all")
	ok(float(more.call([[lane, "lane"], [box(9.5, 4.6, 1, 1), "shrine"]], flat)) == 0.0, "nor where something stands in it")
	var with_pier: float = more.call([[box(-2, 6.02, 11.8, 3), "lane"], [box(10.2, 6.02, 11.8, 3), "lane"]], flat)
	ok(with_pier > 5.5 and with_pier < 10.0, "an opening of 0.4 m counts as shut (%.2f m2)" % with_pier)
	ok(float(more.call([[box(-2, 6.02, 9.0, 3), "lane"], [box(13, 6.02, 9.0, 3), "lane"]], flat)) < 0.3, "one of 6 m does not")
	# beside the end of its edge, as by his piazza's stairs
	var plain := box(0, 0, 20, 6)
	var hole: float = more.call([[lane, "lane"], [box(-3.4, -1, 2, 8), "steps"], [box(-1.5, -1.0, 1.6, 0.9), "lane"]], flat, plain)
	ok(hole > 7.5 and hole < 9.5, "the hole between its end, the steps and the lane (%.2f m2)" % hole)
	var sea: float = more.call([[lane, "lane"], [box(-3.4, -1, 2, 8), "steps"], [box(-1.5, -1.0, 1.6, 0.9), "lane"]], func(p: Vector2) -> float: return 1.0 if p.x > 0.0 else -1.0, plain)
	ok(sea < 0.1, "water between them is not filled up")
	# the sea's side of a corner stays as it was drawn
	var bent := [Vector2(0, 0), Vector2(10, 0), Vector2(10.6, -4)]
	var L := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10.6, -4), Vector2(18, -4), Vector2(18, 6), Vector2(0, 6)])
	ok(Quay.gaps_filled(L, bent, deck, world([[lane, "lane"]], flat)).has(Vector2(10, 0)), "the corner in the edge along the water is still there")
	var twice := Quay.gaps_filled(quay, pts, deck, world([[lane, "lane"]], flat))
	ok(Quay.gaps_filled(twice, pts, deck, world([[lane, "lane"]], flat)) == twice, "a second look adds nothing")
	ok(pts.all(func(q): return twice.has(q)) and not Geometry2D.triangulate_polygon(twice).is_empty(), "its edge is where it was, and it can be paved")
	print("Quay gaps tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
