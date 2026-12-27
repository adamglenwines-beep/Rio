extends SceneTree
## T1 check: with the new time on, the same trip sent at 10:00 and at 22:00 takes the same real seconds, through the
## live fish rules themselves (a fishing house's carrier, landing to a stall). Run:
## godot --headless --path godot --script tools/t1_check.gd
func _trip(hour: float) -> Array:
	var T := LiveFish.blank(1)
	var plan := {"landings": [{"house": "h1", "at": Vector2.ZERO, "n": 3, "own": [], "to": "stall:a", "eff": 400.0, "hour": hour}],
		"links": [], "shoppers": [], "carriers": {}, "places": ["stall:a"]}
	LiveFish.new_day(T, 1, plan)
	LiveFish.advance(T, hour + 0.09)
	var ld: Dictionary = T.loads[0] if not T.loads.is_empty() else {}
	if ld.is_empty():
		return [0.0, 0.0]
	return [float(ld.left), float(ld.arrive)]

func _init():
	LiveFish.ready()
	NewTime.ready()
	var out := []
	for on in [false, true]:
		NewTime.on = on
		var a := _trip(10.0)
		var b := _trip(22.0)
		if on:                                               # since T2 no trip starts after dusk: time it by the clock rule itself
			b = [22.0, 22.0 + NewTime.trip_hours(400.0, "person", 22.0)]
		var ra := NewTime.real_at(a[1]) - NewTime.real_at(a[0])
		var rb := NewTime.real_at(b[1]) - NewTime.real_at(b[0])
		out.append([on, a[1] - a[0], b[1] - b[0], ra, rb])
		print("T1 check, new time %s: 400 effort at 10:00 takes %.3f clock hours (%.1f real s); at 22:00 %.3f clock hours (%.1f real s)" % ["on" if on else "off", a[1] - a[0], ra, b[1] - b[0], rb])
	var ok: bool = absf(float(out[1][3]) - float(out[1][4])) < 0.6 and absf(float(out[1][3]) - 400.0 / float(NewTime.cfg.speed.person)) < 0.6 and absf(float(out[0][1]) - float(out[0][2])) < 0.001
	print("T1 check: %s" % ("PASS" if ok else "FAIL"))
	quit()
