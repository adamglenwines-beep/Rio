extends SceneTree
## F4 (v1.214): anchovy families, grounds, the anchovy stall and the night boats' day. Run from the repo root:
##   godot --headless --path godot -s tests/anchovy_test.gd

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


func svc(kind: String, x: float) -> Dictionary:
	return {"kind": kind, "at": Vector2(x, -3.0), "y": 0.0}


func _initialize() -> void:
	T.ready()
	H.ready()
	var A: Dictionary = T.cfg.trades.anchovy
	var hh = H.new()
	# 1. the data
	ok(str(A.good) == "anchovies" and bool(A.night) and int(A.feeds) == 4 and str(A.near) == "anchovies", "the anchovy trade: anchovies, at night, feeds 4, near an anchovy ground")
	ok(str(T.cfg.goods.anchovies.need) == "food" and str(T.cfg.stalls.anchovy_stall.good) == "anchovies", "anchovies are a food of their own, sold at the anchovy stall")
	ok(T.cfg.colours.has("anchovy"), "the trade has its own colour")
	var mine: Array = T.cfg.colours.anchovy.shades[0]
	var nearest := 9.0
	for k in T.cfg.colours:
		if k != "anchovy" and T.cfg.colours[k] is Dictionary and T.cfg.colours[k].has("shades"):
			for c in T.cfg.colours[k].shades:
				nearest = minf(nearest, Vector3(c[0], c[1], c[2]).distance_to(Vector3(mine[0], mine[1], mine[2])))
	ok(nearest > 0.2, "its colour is far from every other trade's (nearest %.2f)" % nearest)
	var HJ: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/households.json"))
	ok(HJ.services.has("anchovy_stall") and (HJ.needs.food.from as Array).has("anchovy_stall"), "the anchovy stall is a building and serves food")
	var grounds := 0
	for nm in ["capraia", "giannutri", "palmaria", "gorgona"]:
		var I: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/islands/%s.json" % nm))
		var n := (I.resources as Array).filter(func(r): return str(r.kind) == "anchovies").size()
		ok(n >= 1, "%s has an anchovy ground (%d)" % [nm, n])
		grounds += n
	ok(grounds == 5, "five anchovy grounds in all (%d)" % grounds)
	# 2. who may: near the shore and near a ground
	ok(T.can("anchovy", 10.0, {"anchovies": 20.0}) == "", "a shore house 20 m from a ground may fish for anchovies")
	ok(T.can("anchovy", 10.0, {"anchovies": 80.0}).contains("anchovy ground"), "one 80 m away may not: '%s'" % T.can("anchovy", 10.0, {"anchovies": 80.0}))
	ok(T.can("anchovy", 10.0, {}).contains("no anchovy ground"), "nor one on an island with no ground")
	# 3. the catch: fed itself, the rest to the anchovy stall, kept apart from fish
	var town := {"lanes": [lane(0, 900)], "houses": [house("anc", 10, "anchovy"), house("fish", 12, "fishing")], "services": [svc("anchovy_stall", 30), svc("fish_stall", 34)]}
	for i in 4:
		town.houses.append(house("h%d" % i, 30 + i * 3))
	var w: Dictionary = T.work(town, hh)
	ok(int(w.goods.anchovies.caught) == 4 and int(w.goods.anchovies.sold) == 3, "one anchovy family catches for 4 and 3 are sold (%d, %d)" % [int(w.goods.anchovies.caught), int(w.goods.anchovies.sold)])
	ok(int(w.goods.fish.sold) == 5, "fish is counted apart: all 5 sold, the anchovy family buying fish too (%d)" % int(w.goods.fish.sold))
	var both := 0
	for i in 4:
		if w.had.anchovies.has("h%d/0" % i) and w.had.fish.has("h%d/0" % i):
			both += 1
	ok(both == 3, "3 families have both fish and anchovies: two kinds of food (%d)" % both)
	ok(int(w.boats.get("anc", 0)) == 1, "the anchovy family has one boat")
	town["hulls"] = {"gozzo": 1}
	var w2: Dictionary = T.work(town, hh)
	ok(int(w2.get("hulls_used", 0)) == 1, "its gozzo is one of the town's: with one gozzo and a fishing family as well, only one sails")
	# 4. the night boat's day
	var N: Dictionary = T.cfg.night_boats
	var S: Dictionary = T.cfg.boats.sail
	ok(T.night_phase(0.4, S) == 0.0 and T.night_phase(0.6, S) == 0.0, "by day the anchovy boat lies at its mooring")
	var mid := T.night_phase(0.95, S)
	ok(mid > float(S.out_to) and mid < float(S.back_from), "in the night it is out on its ground (%.2f)" % mid)
	ok(T.night_phase(fposmod(float(N.from) + float(N.span) - 0.001, 1.0), S) > float(S.back_to), "it is home by dawn")
	ok(not T.lampara_lit(0.5) and T.lampara_lit(0.95) and T.lampara_lit(0.02), "the lamp is dark by day, lit at night and at first light")
	print("Anchovy tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
