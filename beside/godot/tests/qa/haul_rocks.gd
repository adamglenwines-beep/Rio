extends RefCounted
## P2 (26 Dec 2026): every beach place that the harbour master allows and that has a rock standing within 30 m gets a boat, one after the other, with the course the game itself gives it:
## does its hull pass over a rock that is seen on its way in or out? (A rock in the way of its turn is not drawn as long as a boat lives there: SeaRocks.aside)
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/haul_rocks.gd [--nohaul]
const HD := preload("res://tests/qa/haul_day.gd")
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	var M = f.moorings()
	var key := "fish:91.7,-44.6:0"
	var mine: Dictionary = M.spots[key]
	var W: Dictionary = M.world()
	var b := {"ln": 6.6, "bm": 2.12}
	var S: Dictionary = Trades.cfg.boats.sail
	var T := {"out_from": 0.1, "out_to": 0.4, "back_from": 0.5, "back_to": 0.8, "gather": 0.1, "drift": 0.7, "turn": 0.01, "drift_turn": 0.1}
	var n := {"places": 0, "no room between walls or in shallow water": 0, "rocks that gave way": 0, "places with such a rock": 0, "allowed": 0, "beside a rock": 0, "over a rock": 0, "no course": 0}
	var near := 99.0
	for tid in Towns.ids():
		for s in M.beach(tid):
			n["places"] += 1
			var sp := HarbourMaster._on_beach(b, s, W, [])
			if sp.is_empty():
				continue
			n["allowed"] += 1
			var at: Vector2 = s.at
			for k in ["key", "kind", "town", "bm"]:
				sp[k] = mine[k]
			sp["id"] = {"how": "beach", "at": at}
			SeaRocks.aside = {}
			var was := SeaRocks.seen()
			M.spots[key] = sp
			M.put_aside([{"key": key, "ln": b.ln, "bm": b.bm}])
			if BeachHaul.on() and not HarbourMaster.backs_off(b, s, W).room:
				n["no room between walls or in shallow water"] += 1
			n["rocks that gave way"] += SeaRocks.aside.size()
			n["places with such a rock"] += 1 if not SeaRocks.aside.is_empty() else 0
			var tight: bool = BeachHaul.on() and not HarbourMaster.backs_off(b, s, W).room
			if tight:                                               # between walls or on a shallow shore: does its hull cross a wall there, as it turns?
				M.version += 1
				var D1: Dictionary = M.day_of(key, 0)
				var over := {}
				for i in 200 if D1.ok else 0:
					var g1 := BoatRoutes.at(0.1 + 0.3 * i / 400.0, D1.home, float(sp.yaw) + PI, (D1.way as PackedVector2Array)[-1], T, 0.0, D1.way, BeachHaul.backs(sp))
					if (g1.at as Vector2).distance_to(at) < 45.0:
						var h1 := HarbourMaster.hull(g1.at, Vector2(sin(g1.yaw), cos(g1.yaw)), 6.6, 1.6)
						for o in W.solids:
							if not o.has("top") and (o.c as Vector2).distance_to(g1.at) < float(o.r) + 5.0 and Plots._overlap(h1, o.p):
								over[(o.c as Vector2).round()] = snappedf((g1.at as Vector2).distance_to(at), 0.1)
				n["tight, over a wall"] = int(n.get("tight, over a wall", 0)) + (0 if over.is_empty() else 1)
				if not over.is_empty():
					print("Haul rocks: tight at %s, over %s" % [at, over])
			if not was.any(func(r): return (r.p as Vector2).distance_to(at) < 30.0 and float(r.top) > -0.3):
				continue
			n["beside a rock"] += 1
			M.version += 1
			var D: Dictionary = M.day_of(key, 0)
			if not D.ok:
				n["no course"] += 1
				continue
			var yaw := float(sp.yaw) + (PI if BeachHaul.on() else 0.0)
			var way: PackedVector2Array = D.way
			var worst := [99.0]
			for i in 801:
				var ph := 0.1 + 0.3 * i / 400.0 if i <= 400 else 0.5 + 0.3 * (i - 401) / 400.0
				var g := BoatRoutes.at(ph, D.home, yaw, way[-1], T, 0.0, way, BeachHaul.backs(sp) if BeachHaul.on() else 0.0)
				if (g.at as Vector2).distance_to(at) < 45.0:
					worst = _rock(g.at, g.yaw, worst, at)
			for i in 40:                                            # and on the land and the last metres
				worst = _rock(at.lerp(D.home, i / 40.0), yaw, worst, at)
			near = minf(near, worst[0])
			if worst[0] < 0.0:
				n["over a rock"] += 1
				print("Haul rocks: %s over a rock by %.2f m, %.1f m out" % [at, -worst[0], worst[1]])
	print("Haul rocks: %s, nearest %.2f m" % [n, near])
	m.get_tree().quit()


func _rock(p: Vector2, yaw: float, worst: Array, at: Vector2) -> Array:
	for r in SeaRocks.seen():
		if float(r.top) > -0.3 and (r.p as Vector2).distance_to(p) < 9.0:
			var gap: float = HD._hull(p, Vector2(sin(yaw), cos(yaw)), r.p) - float(r.s) * 0.5
			if gap < worst[0]:
				worst = [gap, p.distance_to(at)]
	return worst
