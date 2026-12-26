extends RefCounted
## T3-net: the fishing tartane of a save through one morning, as they are really moved, no window needed: when each net goes out and is in, how the boat lies to the
## wind, how far it drifts, whether it jumps, whether it is home in time.  --fixed-fps 10 = ten looks a second.
##   godot --headless --fixed-fps 10 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/tar_net_day.gd [--from=40] [--to=215] [--qaspeed=fast] [--midway=90:fast]
const QA := preload("res://tests/qa/qa.gd")


func run(m) -> void:
	var f: PlotField = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	SailingBoat.all = true
	Growth.speed = QA.arg("qaspeed", "slow")
	Coin.clock = float(QA.arg("from", "40"))
	var mid := QA.arg("midway", "").split(":")
	var B := {}
	var real := 0.0
	while Coin.clock < float(QA.arg("to", "215")):
		await m.get_tree().process_frame
		if mid.size() == 2 and Coin.clock > float(mid[0]):
			Growth.speed = mid[1]
			mid = []
		var dt: float = m.get_process_delta_time()
		real += dt
		for b: Node3D in f.boats_node.get_children():
			if b.is_queued_for_deletion() or not b.has_meta("sailing"):
				continue
			var s: SailingBoat = b.get_meta("sailing")
			var k := str(b.get_meta("place", b.name))
			var yaw := atan2(b.transform.basis.z.x, b.transform.basis.z.z)
			var at := Vector2(b.position.x, b.position.z)
			var e: Dictionary = B.get_or_add(k, {"at": at, "yaw": yaw, "fast": 0.0, "spin": 0.0, "was": false, "from": Vector2.ZERO, "behind": 0.0, "since": real})
			if real - e.since < 2.0:                                # (the hour was set: the boats are put where they are then)
				e.at = at
				e.yaw = yaw
			e.fast = maxf(e.fast, at.distance_to(e.at) / dt / maxf(1.0, f._sea_fast))
			e.spin = maxf(e.spin, rad_to_deg(absf(angle_difference(e.yaw, yaw))) / dt / maxf(1.0, f._sea_fast))
			if rad_to_deg(absf(angle_difference(e.yaw, yaw))) / dt / maxf(1.0, f._sea_fast) > 60.0:
				print("TD    %s swings round at once at %.2f" % [k, Coin.clock])
			e.at = at
			e.yaw = yaw
			if s.net == null:
				continue
			if s.net.behind():
				e.behind += dt
			var busy := s.net.busy()
			if busy and not e.was:
				e.from = at
				e.t = real
				print("TD %s begins at %.1f, pace %.2f, may drift %.1f, turns %.0f deg" % [k, Coin.clock, s.net.pace, s.net._most, rad_to_deg(s.net._aim)])
			if busy and s.net.at > 20.6 and s.net.at < 26.0 and not e.has("side"):
				e.side = rad_to_deg(absf(angle_difference(yaw, TarNet.side_on(Wind.way()))))
				print("TD    lines tight at %.1f: %.0f deg from side-on, sail on side %.1f, %d men, %d children" % [Coin.clock, e.side, s.rule.side, s.men(), s.children.filter(func(c): return c.visible).size()])
			if e.was and not busy:
				print("TD    net in at %.1f after %.1f real s, drifted %.1f m" % [Coin.clock, real - e.t, at.distance_to(e.from)])
			e.was = busy
	for k in B:
		print("TD %s: fastest %.2f m/s, turns at most %.0f deg/s, behind its day for %.1f s" % [k, B[k].fast, B[k].spin, B[k].behind])
	m.get_tree().quit()
