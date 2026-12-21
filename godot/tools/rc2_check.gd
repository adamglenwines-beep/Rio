extends SceneTree
## RC2: loads for one family and for two, and the same hold on every kind of boat trip.
## godot --headless --path godot --script tools/rc2_check.gd
func _init() -> void:
	RealCarry.on = true
	RealCarry.apply()
	for houses in [["A"], ["A", "B"]]:
		var T := LiveFish.blank(1)
		var lands := []
		for h in houses:
			lands.append({"house": h, "n": 10 / houses.size(), "hour": 9.0, "eff": 40.0, "to": "store:S", "at": Vector2.ZERO, "own": [], "good": "fish"})
		T.plan = {"landings": lands, "shoppers": [], "places": ["store:S"]}
		var trips := []
		var t := 9.0
		while t < 14.0:
			var before := (T.loads as Array).map(func(ld): return ld.id)
			LiveFish._step(T, t)
			for ld in T.loads:
				if not before.has(ld.id):
					trips.append("%.2f %s %d" % [t, str(ld.carrier), int(ld.n)])
			t += 0.05
		print("RC2 loads, %d famil%s landing 10 fish in all: %s; still at the landings: %d" % [houses.size(), "y" if houses.size() == 1 else "ies", ", ".join(trips), houses.reduce(func(a, h): return a + LiveFish.held(T, "land:" + h), 0)])
	print("RC2 loads: child %d, adult %d, mule %d, cart %d; stone: adult %d, child %d" % [LiveFish.load_of("child"), LiveFish.load_of("person"), LiveFish.load_of("mule"), LiveFish.load_of("cart"), LiveFish.load_of("person", "stone"), LiveFish.load_of("child", "stone")])
	for b in ["gozzo", "tartana", "leudo"]:
		print("RC2 %s: route %d, founding %d, outpost %d" % [b, int(Routes.cfg.boats[b].hold), int(Voyages.cfg.boats[b].hold), int(Outposts.cfg.boats[b].hold)])
	quit()
