extends RefCounted
## N1 (28 Dec 2026): the men who fish from the shore with a rod, in a saved town whose fishing gozzi are taken away: where they stand, their day as it is drawn, every fish counted, and
## what they cost a frame near and far.
##   godot --headless --fixed-fps 5 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/rod.gd
## --bench (in a window): the men drawn and not drawn, in turns, from a place that sees them: milliseconds a frame.
## --keep=1: so many gozzi of each town stay. --shots --out=<dir> (in a window): pictures instead, of the first --men=2 of them (then without --fixed-fps).
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	for tid in Towns.ids():
		var b: Dictionary = f.boat_book(tid)
		b.boats["gozzo"] = int(f.boats_held(tid).get("gozzo", 0)) + int(QA.arg("keep", "0"))
	Coin.clock = float(Coin.cfg.rent.every_seconds) - 2.0        # the next day begins with it
	f._boats_sig = ""
	f.refresh(false)
	var today := Records.today
	var waited := 0
	while Records.today == today:
		await m.get_tree().process_frame
		waited += 1
		if waited % 20 == 0:
			print("Rod: waiting for the next day")
	for i in 20:
		await m.get_tree().process_frame
	var all := []
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		for L in T.plan.get("landings", []):
			if str(L.get("park", "")) == "shore":
				var home = f.live_spot("home:" + str(L.house).get_slice("#", 0), T)
				print("Rod: town %s, %s: %d for the town to %s, own %s, ashore at %.2f, the way there %s; %s" % [str(tid), L.house, L.n, L.to, str(L.own), float(L.hour), str(snappedf(float(L.eff), 0.1)),
					L.men.map(func(q): return "stands at %s, %.1f m over the sea, %.0f m from his door (walk %.0f), %s" % [q.at, q.y, (q.at as Vector2).distance_to(home), q.walk, str(Angling.hours(L, L.men.find(q)))])])
				for i in L.men.size():
					all.append([T, L.house, i])
	print("Rod: %d men with rods, %d drawn as such" % [all.size(), f.anglers.men.size()])
	if QA.has("shots"):
		await _shots(all)
		m.get_tree().quit()
		return
	if QA.has("bench"):
		await _bench(all)
		m.get_tree().quit()
		return
	# a whole day: what each does, and is he drawn once and only once
	var was := {}
	var twice := 0
	var nowhere := 0
	var looks := 0
	var cost := {"near": [[], 0], "far": [[], 0]}
	today = Records.today
	var cam: Camera3D = m.get_viewport().get_camera_3d()
	while Records.today == today:
		await m.get_tree().process_frame
		var hour := f.live_hour()
		for q in all:
			var L = _of(q[0], q[1])
			if L == null:
				continue
			var s := str(Angling.now(q[0], L, q[2], hour).does)
			var k := "%s|%d" % [q[1], q[2]]
			if s != was.get(k, ""):
				print("Rod: %s %s at %.2f" % [k, s, hour])
				was[k] = s
			var who := ("p1:" if q[2] == 0 else "p%d:" % (q[2] + 10)) + str(q[1])
			var c := Angling.looks(who).look as Color
			var walkers := f.movers.guests.filter(func(g): return (g.look as Color).is_equal_approx(c)).size()
			var man: Dictionary = f.anglers.men.get(k, {})
			var stands: bool = not man.is_empty() and man.node != null and man.there > 0.99
			looks += 1
			if s in ["out", "back", "carrying"] and walkers == 0:
				nowhere += 1
				if nowhere < 6:
					print("Rod FAULT: %s %s, but nobody walks (hour %.3f)" % [k, s, hour])
			if walkers > 0 and stands and s != "fishing":
				twice += 1
	print("Rod: %d looks, %d times nowhere, %d times twice" % [looks, nowhere, twice])
	for tid in LiveFish.towns:
		var b := LiveFish.balance(LiveFish.towns[tid])
		print("Rod: town %s: every fish counted: %s (in %d, out %d) %s" % [str(tid), "yes" if bool(b.ok) else "NO", int(b.in), int(b.out), str(LiveFish.towns[tid].count)])
	if all.is_empty():
		m.get_tree().quit()
		return
	Coin.clock = NewTime.real_at(8.5)
	for where in ["near", "far"]:                              # what they cost
		var at: Vector3 = f.anglers.men.values()[0].at
		cam.global_position = at + (Vector3(6, 5, 6) if where == "near" else Vector3(0, 900, 0))
		m.set_process(false)
		for i in 80:
			await m.get_tree().process_frame
			if i == 40:                                          # (it has been asked by now who is near)
				cost[where] = [[], 0]
			cam.global_position = at + (Vector3(6, 5, 6) if where == "near" else Vector3(0, 900, 0))
			var t0 := Time.get_ticks_usec()
			f.anglers._process(0.016)
			cost[where][0].append(Time.get_ticks_usec() - t0)
			cost[where][1] = maxi(cost[where][1], f.anglers.ran)
		cost[where][0].sort()                                    # (the one in the middle: other work of the machine does not count)
		print("Rod: %s: %d microseconds a frame, %d men worked out" % [where, cost[where][0][20], cost[where][1]])
	var tw := Time.get_ticks_usec()
	for i in 100:
		f.angling().walking(8.5)
	print("Rod: who walks: %.1f microseconds a frame" % ((Time.get_ticks_usec() - tw) / 100.0))
	print("Rod: done")
	m.get_tree().quit()


func _bench(all: Array) -> void:
	m.get_viewport().disable_3d = false
	Coin.clock = NewTime.real_at(8.6)
	var man: Dictionary = _of(all[2][0], all[2][1]).men[all[2][2]]
	for v in [["near", 12.0, -25.0], ["town", 60.0, -35.0], ["high", 250.0, -50.0]]:
		QA.look(m, Vector3(man.at.x, 1.0, man.at.y), rad_to_deg(atan2(man.dir.x, man.dir.y)) + 150.0, v[2], v[1])
		for i in 20:
			await m.get_tree().process_frame
		var ms := {true: [], false: []}
		var drawn := {}
		for r in 9:
			print("Rod: round ", r)
			for on: bool in ([true, false] if r % 2 else [false, true]):
				f.anglers.visible = on
				f.anglers.set_process(on)
				for i in 2:
					await m.get_tree().process_frame
				var t0 := Time.get_ticks_usec()
				for i in 4:
					await m.get_tree().process_frame
				drawn[on] = [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
				ms[on].append((Time.get_ticks_usec() - t0) / 4000.0)
		for on in ms:
			ms[on].sort()
		print("Rod: %s: %.1f ms a frame with them (%.1f to %.1f), %.1f without (%.1f to %.1f); draw calls and triangles %s with, %s without; %d of them near" % [v[0], ms[true][4], ms[true][2], ms[true][6],
			ms[false][4], ms[false][2], ms[false][6], drawn[true], drawn[false], f.anglers.near.size()])


func _of(T: Dictionary, house: String):
	for L in T.get("plan", {}).get("landings", []):
		if str(L.house) == house:
			return L
	return null


func _shots(all: Array) -> void:
	var out := QA.arg("out", "/tmp/rod")
	DirAccess.make_dir_recursive_absolute(out)
	m.get_viewport().disable_3d = false
	Growth.speed = "slow"
	var n := 0
	for q in all:
		if n >= int(QA.arg("men", "2")):
			break
		n += 1
		var L = _of(q[0], q[1])
		var man: Dictionary = L.men[q[2]]
		var at := Vector3(man.at.x, man.y + 1.0, man.at.y)
		var sea := rad_to_deg(atan2(man.dir.x, man.dir.y))
		Coin.clock = NewTime.real_at(8.6)
		f.anglers._read()                                        # (he is there at once, he does not fade in)
		for q2 in f.anglers.men.values():
			q2.there = -1.0
		QA.prep(m, 8.6)
		for i in 6:
			await m.get_tree().process_frame
		Growth.speed = "paused"
		for v in [["close", 60.0, -16.0, 7.0], ["behind", 105.0, -22.0, 13.0], ["town", 40.0, -24.0, 28.0]]:
			QA.look(m, at, sea + float(v[1]), v[2], v[3])
			for i in 3:
				await m.get_tree().process_frame
			await QA.snap(m, "%s/%d-%s.png" % [out, n, v[0]], 3)
			if v[0] in ["behind", "town"]:                       # the same place as it was before N1: nobody there
				f.anglers.visible = false
				await QA.snap(m, "%s/%d-%s-before.png" % [out, n, v[0]], 2)
				f.anglers.visible = true
			print("Rod: picture %d-%s" % [n, v[0]])
		Growth.speed = "slow"
	print("Rod: done")
