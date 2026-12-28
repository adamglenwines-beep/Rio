extends SceneTree
## Tests for the piazza as open ground and for hooking on to every lane network (R3, v1.175):
## scripts/households.gd (set_lanes, hooks) and scripts/trades.gd. The layout is Adam's Porto Vecchio at
## v1.170: a piazza with a row of houses along its top edge, one lane arriving at its left side and one at its
## right; the fish stall, shrine and wood store by the left side; a quarry house and a fishing house at the
## right end of the row.  Run:  godot --headless --path godot -s tests/piazza_open_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var fails := 0
var checks := 0
const R := 9.5


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func line(a: Vector2, b: Vector2) -> Dictionary:
	var pts := []
	var ys := []
	var n := int(ceil(a.distance_to(b)))
	for i in n + 1:
		pts.append(a.lerp(b, float(i) / n))
		ys.append(0.0)
	return {"pts": pts, "ys": ys}


func house(id: String, x: float, function := "home") -> Dictionary:
	return {"id": id, "at": Vector2(x, -R - 1.5), "y": 0.0, "home_floors": 1, "function": function, "town": 0, "shore": 10.0}


func svc(kind: String, at: Vector2) -> Dictionary:
	return {"kind": kind, "at": at, "y": 0.0, "town": 0}


func fam(list: Array, id: String) -> Dictionary:
	for f in list:
		if f.house == id and f.floor == 0:
			return f
	return {}


func town(lanes: Array) -> Dictionary:
	var well := svc("fountain", Vector2.ZERO)
	well["edge_r"] = R
	return {"lanes": lanes,
		"houses": [house("seller", -6), house("home", -2), house("fishing", 3, "fishing"), house("quarry", 7, "quarry")],
		"services": [well, svc("fish_stall", Vector2(-6.5, -3)), svc("shrine", Vector2(-7, 2)), svc("wood_store", Vector2(-11.5, 4))]}


func _init() -> void:
	T.ready()
	H.ready()
	var left := line(Vector2(-45, 0), Vector2(-R, 0))                # arrives at the piazza's left side
	var right := line(Vector2(14, -22), Vector2(R + 1.0, -4))        # comes down past the row's right end to the right side
	var eff := {}
	var said := []
	for mode in ["now", "no piazza"]:
		var hh = H.new()
		var tn := town([left, right])
		if mode == "no piazza":                                       # a well whose piazza is not marked: only the lanes and the open ground
			tn.services[0].erase("edge_r")
		var e: Dictionary = hh.house_efforts(tn)
		eff[mode] = e
		var w: Dictionary = T.work(tn, hh)
		eff[mode + "/work"] = w
		said.append("%s: quarry house to the shrine %s, wood store %s; fishing house %s, %s; fish reaching the stall %d, sold %d" % [mode,
			"cut off" if is_inf(e.faith.quarry) else "%.0f" % e.faith.quarry, "cut off" if is_inf(e.fuel.quarry) else "%.0f" % e.fuel.quarry,
			"cut off" if is_inf(e.faith.fishing) else "%.0f" % e.faith.fishing, "cut off" if is_inf(e.fuel.fishing) else "%.0f" % e.fuel.fishing,
			int(w.stalls[0].stock) + int(w.stalls[0].sold), int(w.sold)])
	for s in said:
		print("Piazza test: ", s)
	# now: open ground
	var now: Dictionary = eff["now"]
	var w2: Dictionary = eff["now/work"]
	for id in ["seller", "home", "fishing", "quarry"]:
		ok(float(now.faith[id]) <= float(H.cfg.needs.faith.reach), "%s reaches the shrine across the paving (effort %.0f, reach %d)" % [id, float(now.faith[id]), int(H.cfg.needs.faith.reach)])
		ok(float(now.fuel[id]) <= float(H.cfg.needs.fuel.reach), "%s reaches the wood store (effort %.0f, reach %d)" % [id, float(now.fuel[id]), int(H.cfg.needs.fuel.reach)])
		ok(float(now.water[id]) < 20.0, "%s reaches the well (effort %.0f)" % [id, float(now.water[id])])
	ok(float(now.faith.quarry) < 2.0 * R + 12.0, "and the walk is about straight across: %.0f for about %.0f m" % [float(now.faith.quarry), Vector2(7, -R - 1.5).distance_to(Vector2(-7, 2))])
	ok(int(w2.no_stall) == 0 and int(w2.stalls[0].stock) + int(w2.stalls[0].sold) > 0, "the fishing house carries its spare catch to the stall (%d there)" % (int(w2.stalls[0].stock) + int(w2.stalls[0].sold)))
	ok(str(w2.stalls[0].seller) != "" and int(w2.sold) > 0 and (w2.fed.has("quarry/0") or w2.fed.has("home/0")), "and the houses on the far edge buy fish at the stall (sold %d)" % int(w2.sold))
	# hooking on to every lane network, without the paving
	var bare: Dictionary = eff["no piazza"]
	ok(not is_inf(bare.faith.quarry) and float(bare.faith.quarry) > float(now.faith.quarry), "without the paving the quarry house still reaches the shrine, by hooking on to both lanes, but over open ground at the dearer rate (%.0f against %.0f)" % [float(bare.faith.quarry), float(now.faith.quarry)])
	# a house that really is cut off stays cut off
	var hh2 = H.new()
	var tn2 := town([left, right])
	tn2.houses.append({"id": "far", "at": Vector2(0, -80), "y": 0.0, "home_floors": 1, "function": "home", "town": 0})
	ok(is_inf(hh2.house_efforts(tn2).faith.far), "a house 70 m from the piazza and every lane is still cut off")
	# it is not a lane for carts with steps: a lane that arrives by steps does not let a cart on
	var hh3 = H.new()
	hh3.set_lanes([left, right], H.piazzas_of(town([]).services))
	ok(hh3._net[0] == hh3._net[hh3._p.size() - 1], "the two lanes and the paving are one network")
	print("Piazza open tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
