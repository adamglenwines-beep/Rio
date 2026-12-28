extends SceneTree
## FS1: the ground round placed buildings: which ground is filled and which is not, what stands there, and that nothing of it is saved. No town is played.
##   godot --headless --path godot -s tests/place_ground_test.gd
const Fills := preload("res://scripts/gap_fills.gd")
const Round := preload("res://scripts/place_ground.gd")
var checks := 0
var failed := 0


func ok(what: String, good: bool, more := "") -> void:
	checks += 1
	if not good:
		failed += 1
		print("  FAILED: %s %s" % [what, more])


func rect(x0: float, z0: float, x1: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])


func within(list: Array, p: Vector2) -> bool:
	return list.any(func(q): return Geometry2D.is_point_in_polygon(p, q))


func _init() -> void:
	Households.ready()
	Round.ready()
	for kind in Round.cfg.kinds:
		ok("%s is a building of the game with a door" % kind, PlotField.svc_half(kind).size() == 2 and Households.cfg.services[kind].has("door"))
		ok("%s: cobbles or earth" % kind, str(Round.cfg.kinds[kind].floor) in ["cobbles", "earth"])
		ok("%s: the drawing knows what it is made of" % kind, Fills.look("round:" + kind) == Round.cfg.kinds[kind])
		for W in Round.cfg.kinds[kind].things:
			ok("%s: no pot plants" % kind, not str(W.p).begins_with("pot_") and not str(W.p).begins_with("bowl_") and not str(W.p).begins_with("urn_"))
			if W.has("size") or str(W.p).begins_with("tree:"):
				continue
			for v in (W.v if W.get("v") is Array else [W.get("v", "")]):
				ok("%s: %s %s is a thing of the game" % [kind, W.p, v], PropKit.size(str(W.p), str(v)).length() > 0.05)
	# a building of 6 x 6 m, a lane 1.5 m before it and a house 3 m beside it; open country behind it
	var B := rect(-3, -3, 3, 3)
	var lane := rect(-40, 4.5, 40, 7.5)
	var house := rect(6, -3, 12, 3)
	ok("open country is left as it is", Round._between(B, [], 1.8).is_empty())
	ok("and so is it beside a lane far away", Round._between(B, [rect(-40, 14, 40, 17)], 1.8).is_empty())
	var R := Round._between(B, [lane, house], 1.8)
	ok("between building and lane: paved", within(R, Vector2(0, 3.7)))
	ok("between building and house: paved", within(R, Vector2(4.5, 0)))
	ok("along its own wall near the lane: paved", within(R, Vector2(-4, 2)))
	ok("behind it, away from lane and house: not", not within(R, Vector2(-1.5, -4.5)))
	ok("nor out along the lane", not within(R, Vector2(-9, 3.7)))
	for q in R:
		ok("no outline runs the wrong way round", not Geometry2D.is_polygon_clockwise(q))
	# a new game, and what is saved
	Fills.around = [{"fill": "round:chapel"}]
	ok("nothing of it is saved", Fills.to_save().is_empty() and Fills.all().size() == 1)
	Fills.reset()
	ok("a new game has none", Fills.all().is_empty())
	print("place_ground_test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
