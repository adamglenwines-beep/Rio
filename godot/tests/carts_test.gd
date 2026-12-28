extends SceneTree
## C2: carts go only along lanes with no steps (who carries what is in who_carries.gd). A cart route is blocked by steps and opened by a ramp.
##   godot --headless --path godot --script res://tests/carts_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


## A lane through the given corners [x, z, height], with a point every metre.
func lane(corners: Array) -> Dictionary:
	var pts := []
	var ys := []
	for c in corners.size() - 1:
		var a := Vector2(corners[c][0], corners[c][1])
		var b := Vector2(corners[c + 1][0], corners[c + 1][1])
		var n := int(a.distance_to(b))
		for i in range(0 if c == 0 else 1, n + 1):
			pts.append(a.lerp(b, float(i) / float(n)))
			ys.append(lerpf(float(corners[c][2]), float(corners[c + 1][2]), float(i) / float(n)))
	return {"pts": pts, "ys": ys}


func _initialize() -> void:
	T.ready()
	H.ready()
	Carrying.ready()
	var C: Dictionary = Carrying.cfg
	var hh = H.new()
	var grade := float(C.cart_grade)
	# a quarry at the bottom of a steep lane (30 cm a metre: steps), its store house at the top
	var steep := lane([[0, 0, 0.0], [100, 0, 30.0]])
	var sv := [{"kind": "store_house", "at": Vector2(98, -3), "y": 29.4}]
	ok(30.0 / 100.0 > grade, "the lane is steeper than a cart can take (%d cm a metre; carts take %d)" % [30, roundi(grade * 100.0)])
	hh.set_lanes([steep])
	var open_map := hh.effort_map(["store_house"], sv)
	var cart_map := hh.effort_map(["store_house"], sv, grade)
	ok(not is_inf(open_map[0]) and is_inf(cart_map[0]), "on foot the store can be reached from the bottom; by cart it cannot")
	# a ramp: a second, longer lane that climbs gently (never over 15 cm a metre) round to the same place
	var ramp := lane([[0, 0, 0.0], [0, 100, 10.0], [100, 100, 20.0], [100, 0, 30.0]])
	hh.set_lanes([steep, ramp])
	cart_map = hh.effort_map(["store_house"], sv, grade)
	ok(not is_inf(cart_map[0]), "with the ramp drawn a cart can reach the store")
	ok(cart_map[0] > open_map[0], "its way is longer than the steps (%d against %d effort)" % [roundi(cart_map[0]), roundi(open_map[0])])
	# one step in a level street does not stop a cart; a flight of steps does
	var one_step := lane([[0, 0, 0.0], [20, 0, 0.0], [21, 0, 0.3], [40, 0, 0.3]])
	hh.set_lanes([one_step])
	var far_end := [{"kind": "store_house", "at": Vector2(39, -3), "y": 0.3}]
	ok(not is_inf(hh.effort_map(["store_house"], far_end, grade)[0]), "one 30 cm step in a level street: the cart gets through (its slope is taken over %d m)" % int(H.cfg.effort.cart_span))
	var flight := lane([[0, 0, 0.0], [20, 0, 0.0], [26, 0, 1.8], [40, 0, 1.8]])
	hh.set_lanes([flight])
	far_end[0].y = 1.8
	ok(is_inf(hh.effort_map(["store_house"], far_end, grade)[0]) and not is_inf(hh.effort_map(["store_house"], far_end)[0]), "a 6 m flight of steps: the cart does not")
	print("Cart tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)
