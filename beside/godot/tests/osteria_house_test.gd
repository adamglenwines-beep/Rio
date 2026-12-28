extends SceneTree
## O1 (v1.215): an osteria as a house function. Run from the repo root:
##   godot --headless --path godot -s tests/osteria_house_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func lane(x0: float, x1: float) -> Dictionary:
	var pts := []
	var ys := []
	for i in int(absf(x1 - x0)) + 1:
		pts.append(Vector2(x0 + i, 0.0))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, function := "home", floors := 1) -> Dictionary:
	return {"id": id, "at": Vector2(x, 4.0), "y": 0.0, "home_floors": floors, "function": function}


func _initialize() -> void:
	T.ready()
	H.ready()
	Uses.ready()
	var R: Dictionary = Uses.cfg.osteria_house
	ok(Uses.cfg.uses.has("osteria_house") and bool(R.needs_piazza), "the osteria house is a function, only by a piazza")
	var PJ: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/play.json"))
	ok((PJ.functions as Array).has("osteria_house"), "it is offered in the game's list of functions")
	ok(T.cfg.colours.has("osteria_house"), "it has a trade colour")
	var mine: Array = T.cfg.colours.osteria_house.shades[0]
	var nearest := 9.0
	for k in T.cfg.colours:
		if k != "osteria_house" and T.cfg.colours[k] is Dictionary and T.cfg.colours[k].has("shades"):
			for c in T.cfg.colours[k].shades:
				nearest = minf(nearest, Vector3(c[0], c[1], c[2]).distance_to(Vector3(mine[0], mine[1], mine[2])))
	ok(nearest > 0.2, "its colour is far from every other trade's (nearest %.2f)" % nearest)
	var props := (R.front as Array).map(func(p): return str(p.prop))
	ok(props.has("awning") and props.has("cafe_set") and (props.has("planter") or props.has("pot_flowers")), "its front: an awning, tables and chairs, pot plants (%s)" % str(props))
	# the piazza rule, through the hook the field sets
	var hh := {"m": Vector2.ZERO, "w": 6.0}
	Uses.piazza_touch = func(_h): return false
	ok(Uses.can(hh, "osteria_house") == str(R.why), "a house that touches no piazza cannot: '%s'" % Uses.can(hh, "osteria_house"))
	Uses.piazza_touch = func(_h): return true
	ok(Uses.can(hh, "osteria_house") == "", "one that touches a piazza can")
	# it works like the osteria building: wine from the winemakers, poured by its own family
	var town := {"lanes": [lane(0, 300)], "services": [{"kind": "osteria", "at": Vector2(20, -3), "y": 0.0, "house": "inn"}],
		"houses": [house("inn", 22, "osteria_house"), house("wine", 40, "winemaker"), house("a", 26), house("b", 30), house("c", 34)]}
	var w: Dictionary = T.work(town, hh_new())
	var st: Dictionary = w.stalls[0]
	ok(str(st.kind) == "osteria" and str(st.seller) == "inn", "the osteria's innkeeper is the house's own family (%s)" % str(st.seller))
	ok(str(w.jobs.get("inn", "")) == str(T.cfg.stalls.osteria.job), "its job shows as %s" % str(w.jobs.get("inn", "")))
	ok(int(w.goods.wine.sold) > 0, "it pours the winemakers' wine (%d sold)" % int(w.goods.wine.sold))
	var town2 := town.duplicate(true)
	town2.services[0].erase("house")
	var w2: Dictionary = T.work(town2, hh_new())
	ok(str(w2.stalls[0].seller) != "inn", "the osteria building needs a plain home for its innkeeper, as before (%s)" % str(w2.stalls[0].seller))
	Uses.piazza_touch = Callable()
	print("Osteria house tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func hh_new():
	return H.new()
