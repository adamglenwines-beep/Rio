extends SceneTree
## U2 (v1.227): the materials for an upgrade are carried to the house before the builders start: real loads, stone
## taking 2 places, every piece counted over 30 days, no lane, a lane deleted in the middle, the house removed, called
## off, and a save with loads on the road.
##   godot --headless --path . -s tests/works_carry_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


var speed := {"person": 2400.0, "mule": 2600.0, "cart": 3000.0}


func run(hours: float, carriers: Dictionary, eff: Callable) -> Array:
	var done := []
	var t := BuildingWorks.clock
	var end := t + hours
	while t < end - 0.0001:
		t += 0.05
		done.append_array(BuildingWorks.carry(t, carriers, eff, func(_i): return false, speed))
		BuildingWorks.tick(0.05 / 24.0)
	return done


func pieces(stock: Dictionary, used: Dictionary) -> Dictionary:
	var out := {}
	for g in ["stone", "wood"]:
		var n := int(stock.get(g, 0)) + int(used.get(g, 0))
		for id in BuildingWorks.list:
			n += int(BuildingWorks.list[id].get("need", {}).get(g, 0))
		out[g] = n
	return out


func _init() -> void:
	BuildingWorks.ready()
	LiveFish.ready()
	BuildingWorks.reset()
	var C := {0: {"mule": 1, "cart": 0, "porter": 0}}
	var near := func(_id: String) -> float: return 260.0
	# one house: 10 stone and 6 wood, set aside when approved
	BuildingWorks.start("h1", 2, 0, {"stone": 10, "wood": 6}, 30)
	ok(not BuildingWorks.supplied("h1") and BuildingWorks.words("h1").begins_with("Waiting for its materials: 0 of 10 stone"), "approved: waiting for its materials (%s)" % BuildingWorks.words("h1"))
	BuildingWorks.carry(0.05, C, near, func(_i): return false, speed)
	ok(BuildingWorks.loads.size() == 1 and int(BuildingWorks.loads[0].n) == 4 and str(BuildingWorks.loads[0].good) == "stone", "a mule takes 4 stone (stone takes 2 places of its 8)")
	var left0 := float(BuildingWorks.list.h1.left)
	run(0.5, C, near)
	ok(absf(float(BuildingWorks.list.h1.left) - left0) < 0.0001, "the builders wait while the goods are carried")
	run(3.0, C, near)
	ok(BuildingWorks.supplied("h1"), "everything has come: %s" % BuildingWorks.words("h1"))
	run(30.0, C, near)
	ok(BuildingWorks.done("h1"), "then the building time runs and the work is done")
	BuildingWorks.reset()
	# 30 days, three houses, every piece counted (none made, none lost)
	var stock := {"stone": 100, "wood": 60}
	var used := {}
	var start := pieces(stock, used)
	for i in 3:
		var need := {"stone": 10 + i * 4, "wood": 6}
		for g in need:
			stock[g] = int(stock[g]) - int(need[g])
		BuildingWorks.start("h%d" % i, 2, 0, need, 20)
	ok(pieces(stock, used) == start, "approved: the goods are set aside, none made, none lost (%s)" % str(pieces(stock, used)))
	for d in 30:
		run(24.0, C, near)
		for id in BuildingWorks.list.keys():
			if BuildingWorks.done(str(id)):
				for g in BuildingWorks.list[id].need:
					used[g] = int(used.get(g, 0)) + int(BuildingWorks.list[id].need[g])
				BuildingWorks.finish(str(id))
	ok(BuildingWorks.list.is_empty() and pieces(stock, used) == start, "30 days: all three built; every piece of stone and wood counted (%s, start %s)" % [str(pieces(stock, used)), str(start)])
	# no lane: nothing moves, the card says why
	BuildingWorks.reset()
	BuildingWorks.start("far", 2, 0, {"stone": 6}, 0)
	run(2.0, C, func(_id): return INF)
	ok(BuildingWorks.loads.is_empty() and str(BuildingWorks.list.far.why) != "" and BuildingWorks.words("far").contains("no lane"), "no lane: nothing moves, and it says why (%s)" % BuildingWorks.words("far"))
	# a lane deleted in the middle: the load on its way still arrives, no more set out
	BuildingWorks.reset()
	BuildingWorks.start("mid", 2, 0, {"stone": 12}, 0)
	BuildingWorks.carry(0.05, C, near, func(_i): return false, speed)
	var on_road := BuildingWorks.loads.size()
	run(1.0, C, func(_id): return INF)
	ok(on_road == 1 and int(BuildingWorks.list.mid.came.get("stone", 0)) == 4 and BuildingWorks.loads.is_empty(), "a lane deleted in the middle: the load on its way arrives (4 came), no more set out")
	# called off (or the house removed): the goods go back, loads on the way turn back
	BuildingWorks.reset()
	BuildingWorks.start("off", 2, 0, {"stone": 10, "wood": 4}, 25)
	BuildingWorks.carry(0.05, C, near, func(_i): return false, speed)
	var back := BuildingWorks.call_off("off")
	ok(int(back.get("stone", 0)) == 10 and int(back.get("wood", 0)) == 4 and BuildingWorks.loads.is_empty() and not BuildingWorks.has("off"), "called off: all 10 stone and 4 wood go back, the load turns back (%s)" % str(back))
	# saved with loads on the road
	BuildingWorks.reset()
	BuildingWorks.start("sv", 2, 0, {"stone": 10}, 0)
	BuildingWorks.carry(0.05, C, near, func(_i): return false, speed)
	var saved: Variant = str_to_var(var_to_str(BuildingWorks.to_save()))
	run(4.0, C, near)
	var came_a := int(BuildingWorks.list.sv.came.get("stone", 0))
	BuildingWorks.from_save(saved)
	ok(BuildingWorks.loads.size() == 1, "loaded: the load is still on the road")
	run(4.0, C, near)
	ok(int(BuildingWorks.list.sv.came.get("stone", 0)) == came_a, "and the same comes as without the save (%d)" % came_a)
	# a cart, carts only where there are no steps; persons take 1 stone
	BuildingWorks.reset()
	BuildingWorks.start("p", 2, 0, {"stone": 3}, 0)
	BuildingWorks.carry(0.05, {0: {"mule": 0, "cart": 1, "porter": 2}}, near, func(_i): return false, speed)
	ok(BuildingWorks.loads.size() == 2 and BuildingWorks.loads.all(func(l): return str(l.who) == "person" and int(l.n) == 1), "a cart where there are steps stays; two porters take 1 stone each")
	BuildingWorks.reset()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)
