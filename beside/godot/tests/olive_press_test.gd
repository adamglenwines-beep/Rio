extends SceneTree
## O2 (28 Dec 2026): the olive press is a house's function, chosen with the place tool.
##   godot --headless --path godot -s tests/olive_press_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
const PY := preload("res://scripts/press_yard.gd")

var fails := 0
var checks := 0


func ok(yes: bool, what: String) -> void:
	print(("PASS " if yes else "FAIL ") + what)
	fails += 0 if yes else 1
	checks += 1


func house(id: String, town: int, function := "home", floors := 1) -> Dictionary:
	return {"id": id, "town": town, "home_floors": floors, "function": function}


func overlap(l: Array, taken: Array) -> bool:
	for i in l.size():
		var a := [float(l[i].u) - float(l[i].from), float(l[i].u) + float(l[i].to)]
		for t in taken:
			if a[1] > float(t[0]) and a[0] < float(t[1]):
				return true
		for j in i:
			if a[1] > float(l[j].u) - float(l[j].from) and a[0] < float(l[j].u) + float(l[j].to):
				return true
	return false


func _initialize() -> void:
	T.ready()
	H.ready()
	Uses.ready()
	Coin.ready()
	PY.ready()
	var play: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/play.json"))
	var S: Dictionary = H.cfg.services.olive_press
	ok((play.services as Array).has("olive_press") and PY.as_use("olive_press") == "olive_press", "its button is among the placed buildings, and chooses a house")
	ok(not (play.functions as Array).has("olive_press"), "it is not in the row of house functions")
	ok(not S.has("building") and not S.has("half") and PY.as_use("store_house") == "", "the big building is gone; other buildings are still placed")
	ok(Coin.cost("olive_press") == 40 and int(T.cfg.trades.olive_grower.press.each) == 3, "40 coin, and it serves 3 grower families")
	ok(Uses.can({"m": Vector2.ZERO, "w": 3.0, "front_rise": 2.0}, "olive_press") == "", "any house may be one, narrow or on a slope")
	var hs := [house("a", 0, "olive_press"), house("b", 0, "olive_press", 3), house("c", 1, "olive_press"), house("d", 0), house("e", 0, "olive_press", 0)]
	ok(PY.count(hs, "olive_press", 0) == 2 and PY.count(hs, "olive_press", 1) == 1 and PY.count(hs, "olive_press", 2) == 0, "one press a house, whatever its storeys, for its own town, and none where nobody lives")
	var mine: Array = T.cfg.colours.olive_press.shades[0]
	var nearest := 9.0
	for k in T.cfg.colours:
		if k != "olive_press" and T.cfg.colours[k] is Dictionary and T.cfg.colours[k].has("shades"):
			for c in T.cfg.colours[k].shades:
				nearest = minf(nearest, Vector3(c[0], c[1], c[2]).distance_to(Vector3(mine[0], mine[1], mine[2])))
	ok(nearest > 0.2, "its colour is far from every other trade's (nearest %.2f)" % nearest)
	# along the front: clear of the doors, of each other and of the corners
	var free := func(_p: Dictionary, _u: float) -> bool: return true
	var doors := [[2.0, 5.0], [6.2, 7.9]]
	var wide := PY.along_front(11.0, doors, 3.5, free)
	ok(wide.size() >= 4 and str(wide[0].prop) == "press_wheel" and not overlap(wide, doors), "a wide front: %s" % str(wide.map(func(p): return "%s %.1f" % [p.prop, p.u])))
	var small := PY.along_front(5.0, [[0.4, 2.1]], 1.2, free)
	ok(small.size() >= 1 and not overlap(small, [[0.4, 2.1]]) and small.all(func(p): return p.u - p.from > 0.0 and p.u + p.to < 5.0), "a narrow front: %s" % str(small.map(func(p): return "%s %.1f" % [p.prop, p.u])))
	ok(PY.along_front(3.0, [[0.0, 3.0]], 1.5, free).is_empty(), "a front that is all door has nothing before it")
	ok(PY.along_front(11.0, doors, 3.5, func(_p: Dictionary, _u: float) -> bool: return false).is_empty(), "nor one with no free ground")
	PropKit.ready()
	ok((PY.cfg.front.pieces + PY.cfg.yard.pieces).all(func(p): return PropKit.pieces.has(str(p.prop))), "every piece is in the kit")
	print("Olive press tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
