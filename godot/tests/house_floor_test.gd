extends SceneTree
## N9 (27 Dec 2026): how high a house's ground floor lies, by rule (scripts/house_floor.gd). The same with real clicks: tests/qa/behind_row.gd.
##   godot --headless --path godot --script res://tests/house_floor_test.gd

var checks := 0
var failed := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		failed += 1
		print("FAILED: ", what)


func _initialize() -> void:
	var p := Vector2(10, 20)                                    # before the front wall; the front looks along +y, the hill rises behind it
	var out := Vector2(0, 1)
	ok(HouseFloor.at_door(p, out, [], [], 2.0) == 2.0, "with no lane anywhere: the ground at its door, or the piazza")
	ok(HouseFloor.at_door(p, out, [], [p + Vector2(0, 2), 2.4], 2.0) == 2.4, "a lane before its door gives the floor")
	ok(HouseFloor.at_door(p, out, [], [p + Vector2(0, -3), 5.5], 2.0) == 2.0, "a lane close behind it does not")
	ok(HouseFloor.at_door(p, out, [], [p + Vector2(0, -12), 7.5], 2.0) == 2.0, "nor one further up the hill")
	ok(HouseFloor.at_door(p, out, [], [p + Vector2(0, 9), 1.0], 2.0) == 2.0, "nor one far out before it")
	ok(HouseFloor.at_door(p, out, [p + Vector2(0, 1.5), 2.2], [p + Vector2(0.5, 1), 3.0], 2.0) == 2.2, "its own lane comes before a side lane that is nearer")
	ok(HouseFloor.at_door(p, out, [p + Vector2(0, -8), 6.0], [p + Vector2(0, -8), 6.0], 2.0) == 2.0, "even its own lane does not count when it lies behind it")
	var h := {"a": Vector2(7, 19), "b": Vector2(13, 19), "floor_y": 2.0, "front_rise": 0.0, "door_at": ""}
	var kept := HouseFloor.settle({}, h)
	ok(kept.gives.floor_y == 2.0 and kept.gives.has("front_rise") and kept.gives.has("door_at"), "an approved house keeps its floor, how its front rises and which end its door is at")
	var up: Dictionary = h.duplicate()
	up.floor_y = 5.5
	up.door_at = "last"
	ok(HouseFloor.settle(kept, up, true) == kept, "a house with a family in it keeps them whatever is built round it")
	ok(HouseFloor.settle(kept, up, false).gives.floor_y == 5.5, "one nobody lives in yet is raised rather than have its door buried")
	up.floor_y = 1.0
	ok(HouseFloor.settle(kept, up, false) == kept, "but it does not sink")
	up.b = Vector2(14, 19)
	ok(HouseFloor.settle(kept, up, true).gives.floor_y == 1.0, "a plot drawn anew gets a new floor")
	kept = str_to_var(var_to_str(kept))                           # (as a saved game holds it)
	ok(HouseFloor.settle(kept, h, true).gives.floor_y == 2.0, "it is the same after saving and loading")
	# LEVELS: one that sank into a terrace in an older version
	ok(HouseFloor.sunk(kept, 4.5, 4.5, 0.7), "a kept floor far under the terrace before its door is sunk")
	ok(not HouseFloor.sunk(kept, 2.5, 2.5, 0.7), "a little lower is not")
	ok(not HouseFloor.sunk(kept, 4.5, NAN, 0.7), "nor is one with no terrace before its door")
	ok(not HouseFloor.sunk(kept, 1.0, 1.0, 0.7), "nor one that lies higher")
	# the player raises or lowers the piazza: the houses at it go along, a family in them or not
	kept = HouseFloor.settle({}, h)
	var was := {"floor_y": 2.0, "front_rise": 0.0, "door_at": "", "step": 0.5}
	var now: Dictionary = h.duplicate()
	now.floor_y = 2.5
	ok(is_equal_approx(HouseFloor.follow(kept, was, now).gives.floor_y, 2.5), "a house on the paving goes up with it")
	ok(kept.gives.floor_y == 2.0, "(what it had before is not written over)")
	was.step = -0.5
	now.floor_y = 1.5
	ok(is_equal_approx(HouseFloor.follow(kept, was, now).gives.floor_y, 1.5), "and down with it")
	was.floor_y = 2.4                                            # (a road laid later, close before its door, stands higher than the floor it kept)
	now.floor_y = 2.2
	ok(is_equal_approx(HouseFloor.follow(kept, was, now).gives.floor_y, 1.5), "by the paving's own step, whatever a road laid later would say")
	was = {"floor_y": 2.0, "front_rise": 0.0, "door_at": "", "step": 0.0}
	now.merge({"floor_y": 2.2, "front_rise": 0.3, "door_at": "last"}, true)
	var anew := HouseFloor.follow(kept, was, now)
	ok(anew.gives.floor_y == 2.2 and anew.gives.door_at == "last" and anew.gives.front_rise == 0.3, "a house on a lane that went up with the piazza is settled anew")
	now.merge({"floor_y": 2.0, "front_rise": 0.0, "door_at": ""}, true)
	ok(HouseFloor.follow(kept, was, now) == kept, "one on a lane that did not move stays")
	was.floor_y = 5.5
	now.floor_y = 5.5
	ok(HouseFloor.follow(kept, was, now) == kept, "also where a road laid later would give it another floor")
	was.floor_y = 2.4
	now.floor_y = 2.6
	ok(is_equal_approx(HouseFloor.follow(kept, was, now).gives.floor_y, 2.2), "and it goes only as far as that road does")
	print("House floor tests: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
