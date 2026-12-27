extends SceneTree
## V11 (26 Dec 2026): the rules for lit windows (scripts/window_lights.gd). godot --headless --path godot --script tests/window_lights_test.gd
var n := 0
var bad := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)


## All windows of a made-up street: 60 houses with 3 floors of 4 windows. Back: [[house, window, plan]]
func street(use: String, wealth: String, lived := true, families := 1) -> Array:
	var out := []
	for i in 60:
		var h := {"seed": 1000 + i * 17, "use": use, "wealth": wealth, "families": families, "lived": lived}
		for f in 3:
			for k in 4:
				var w := {"wall": 0, "floor": f, "u": 0.9 + k * 1.8, "kind": "window", "main": f == 0 and k == 0}
				out.append([h, w, WindowLights.plan(h, w)])
	return out


func share(s: Array, hour: float) -> float:
	var k := 0
	for q in s:
		k += 1 if WindowLights.lit(q[2], hour) > 0.5 else 0
	return float(k) / s.size()


func _init() -> void:
	var s := street("home", "middle")
	ok(str(s) == str(street("home", "middle")), "the same street has the same windows every time")
	ok(share(s, 12.0) == 0.0 and share(s, 16.5) == 0.0 and share(s, 7.0) == 0.0, "no window is lit by day")
	ok(share(s, 20.0) > 0.3 and share(s, 20.0) < 0.8, "in the evening some are lit and some are not (%.2f)" % share(s, 20.0))
	ok(share(s, 2.0) < 0.08, "at two in the morning nearly all are dark (%.2f)" % share(s, 2.0))
	ok(share(s, 22.0) < share(s, 20.5), "fewer at ten than at half past eight")
	var ons := {}
	var offs := {}
	for q in s:
		if q[2].on < 90.0:
			ons[snappedf(q[2].on, 0.01)] = true
			offs[snappedf(q[2].off, 0.01)] = true
			ok(q[2].off >= q[2].on + 0.4, "a lamp burns for a while once it is lit")
	ok(ons.size() > 60 and offs.size() > 90, "they are lit and put out one by one (%d and %d moments)" % [ons.size(), offs.size()])
	for q in s:
		if q[1].main:
			ok(q[2].on < 90.0, "a family's own room is lit")
	ok(share(street("home", "poor"), 20.0) < share(street("home", "rich"), 20.0), "a poor street shows fewer lights than a rich one")
	ok(street("home", "middle", false).all(func(q): return WindowLights.lit(q[2], 20.0) == 0.0 and WindowLights.lit(q[2], 5.0) == 0.0), "nobody lives there: dark")
	# rooms
	var o := street("osteria_house", "middle")
	ok(o.all(func(q): return (q[2].room == "osteria") == (q[1].floor == 0)), "the osteria is on the ground floor, a home above it")
	ok(o.all(func(q): return q[1].floor != 0 or (WindowLights.lit(q[2], 0.4) > 0.9 and WindowLights.lit(q[2], 1.2) == 0.0)), "the osteria is lit past midnight and dark by one")
	ok(street("anchovy", "poor").all(func(q): return (q[2].room == "fisher") == (q[1].floor == 0)), "a fishing family has its fishing room on the ground floor")
	ok(street("anchovy", "poor").any(func(q): return WindowLights.lit(q[2], 4.6) > 0.5), "fishing families are up before the sun")
	ok(street("home", "rich").any(func(q): return q[2].room == "dining") and s.all(func(q): return q[2].room != "dining"), "only prosperous homes have a dining room")
	ok(s.all(func(q): return q[2].room in WindowLights.cfg.rooms.order), "every room has its picture")
	# soft, never at once
	var p: Dictionary = s[0][2]
	var most := 0.0
	var h := 17.0
	while h < 23.9:
		most = maxf(most, absf(WindowLights.lit(p, h + 0.01) - WindowLights.lit(p, h)))
		h += 0.01
	ok(most < 0.12, "a lamp comes up softly (%.2f in a hundredth of an hour)" % most)
	# two families in a house keep their own hours
	var two := {"seed": 77, "use": "home", "wealth": "middle", "families": 2, "lived": true}
	ok(absf(WindowLights.bedtime(two, 0) - WindowLights.bedtime(two, 1)) > 0.001 and WindowLights.bedtime(two, 0) == WindowLights.bedtime(two, 2), "two families go to bed at different hours")
	# the window that is lit in every home is one that can be seen: [piece, wall, floor, kind, behind closed shutters]
	ok(WindowRooms._main([[null, 0, 0, "door", false], [null, 0, 0, "window", true], [null, 0, 1, "window", false], [null, 1, 0, "window", false]]) == 3, "the first open window on the ground floor")
	ok(WindowRooms._main([[null, 0, 0, "window", true], [null, 0, 1, "window", true], [null, 0, 1, "balcony", false]]) == 2, "none open there: the first open one higher up")
	ok(WindowRooms._main([[null, 0, 0, "door", false], [null, 0, 0, "window", true]]) == 1 and WindowRooms._main([]) == -1, "all closed: simply the first one")
	var bay := {"bays": [{"u": 0.9, "ground": "window", "shut0": "CC", "upper": ["window", "door"], "shut1": "OC", "shut2": "CC"}]}
	ok(WindowRooms._shut(bay, 0.9, 0) and not WindowRooms._shut(bay, 0.9, 1) and not WindowRooms._shut(bay, 0.9, 2) and not WindowRooms._shut(bay, 2.7, 0), "only a window with both shutters closed is shut")
	for i in 40:
		var up := WindowLights.plan({"seed": i * 31, "use": "home", "wealth": "poor", "families": 1, "lived": true}, {"wall": 0, "floor": 1, "u": 0.9, "kind": "window", "main": true})
		ok(up.room != "bedroom" and WindowLights.lit(up, 19.5) > 0.5, "a family that lives upstairs has its light on in the evening")
	ok(float(WindowLights.cfg.soft_hours.value) <= 0.25, "a lamp comes up within a quarter of an hour (the lights in front of windows count on it)")
	# the shader knows where the pictures lie
	var code := FileAccess.get_file_as_string("res://shaders/window_rooms.gdshader")
	var pics := 0
	for r in WindowLights.cfg.rooms.order:
		pics += (WindowLights.cfg.rooms[r].looks as Array).size()
	ok(pics == 2 * (WindowLights.cfg.rooms.order as Array).size() and code.contains("abt[%d]" % pics) and code.contains("far_col[%d]" % pics), "the shader has as many pictures as the list: two for each room (K8)")
	ok(FileAccess.get_file_as_string("res://textures/windows/rooms.webp.import").contains("slices/vertical=%d" % pics), "and so has the picture file")
	# K8: two versions of each room
	ok(s.all(func(q): return q[2].look in [0, 1]) and s.any(func(q): return q[2].room == "kitchen" and q[2].look == 0) and s.any(func(q): return q[2].room == "kitchen" and q[2].look == 1), "both kitchens are seen in one street")
	ok(s.all(func(q): return q[2].look == WindowLights.look(q[0], q[2].room, q[1].floor)), "all windows of a room on one floor show the same version of it")
	ok(street("home", "poor").all(func(q): return q[2].room != "bedroom" or q[2].look == 0), "a poor family has no papered bedroom")
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
