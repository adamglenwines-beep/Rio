extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## T3-hoist (27 Dec 2026): the leudo's hoist and the crews in the whole game.
## --count, with --qasave=late --more (its sea routes sail with leudi and tartane, a trading ship calls, a founding boat is at sea): one whole day in
##   numbers: how many men are aboard or beside each boat at every moment (tartana 2, leudo and trading ship 3; nobody at a berth by night), who comes or
##   goes out of nothing, how the lifts go, and what it costs. No window needed:
##   godot --headless --fixed-fps 5 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/hoist.gd --count --more [--qaspeed=slow] [--say]
##   The eye stays beside one boat (--near=route:1), since the sea only tips boats near the picture, and Probe looks at every frame when all is in its place:
##   does the block hang under the mast's head, are the walkers' feet on the deck, does a load keep clear of hatch and rail.
##   --turned: route 1 the other way round, so that it is loaded at a pier in the morning.
##   --saveat=0.4 (part of the day; --tomorrow: of the next one): saved there as "hoistmid" and everything that hangs, stands or walks written down; then --qasave=hoistmid --at: the same after loading
## Films, in a small new town with a dock (one leudo comes in, is unloaded and leaves), one picture a frame, --fixed-fps says how many a second:
##   far.sh ... godot --path godot --rendering-method forward_plus ... --fixed-fps 12 -- --play --qa=res://tests/qa/hoist.gd --out=DIR
##   [--plan=close:-8:12:1,40m:0:63:12 ...] view (close, deck, pier, walk, low, 40m, 150m) : from : to (seconds since it was tied up) : a picture every so many frames
##   [--place=pier|dock|quay] [--way=off|on]: at a pier, off the dock's end (as the trading ship), at a quay; it is unloaded, or loaded in the morning
##   [--goods=wine:20,salt:20] [--stay=63] [--hour=10]
var m
var f


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	if QA.has("count") or QA.has("at"):
		await _count()
	else:
		QA.prep(m, float(QA.arg("hour", "10")))
		await _films(QA.arg("out", "/tmp/hoist"))
	print("QA hoist: done")
	m.get_tree().quit()


# ---- films

func _films(out: String) -> void:
	var B = load("res://tests/qa/big_boats.gd").new()          # (the same small town, its dock and its berths)
	B.m = m
	B.f = f
	B._harbour()
	_piers(int(QA.arg("joints", "12")))                        # (the dock alone does not reach water deep enough for a leudo)
	var hm = f.moorings()
	var pier: Dictionary = f.services.filter(func(q): return str(q.kind) == "pier")[-1]
	var dock: Dictionary = f.services.filter(func(q): return str(q.kind) == "dock")[0]
	var d0: Vector2 = (dock.dir as Vector2).normalized()
	for i in 60:                                               # till it has a berth for one: here and there along the shore, this way and that
		hm.refresh()
		hm._solids = hm._solid_things()
		var list: Array = hm.boats() + [Mooring._boat("qa:leudo", "leudo", 0, Vector2(66, -66), Vector2(66, -66), 160.0)]
		for k in list.size():
			list[k]["i"] = k
		B._spots = HarbourMaster.allot(list, hm.world(), {})
		if str(B._spots.get("qa:leudo", {}).get("how", "")) == "deck":
			break
		pier.at = (dock.at as Vector2) + d0.orthogonal() * [14.0, -14.0, 22.0, -22.0, 30.0, -30.0, 38.0, -38.0, 46.0, -46.0][i % 10]
		pier.dir = d0.rotated(deg_to_rad([0.0, 25.0, -25.0, 50.0, -50.0, 75.0][i / 10]))
	f.refresh()
	print("QA hoist: pier at %s, dir %s" % [str(pier.at), str(pier.dir)])
	Coin.clock = 40.0
	Growth.speed = "slow"
	for i in 6:
		await m.get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(out)
	var sp: Dictionary = B._spots["qa:leudo"]
	var where := QA.arg("place", "pier")                       # --place=dock: off the dock's end, as the trading ship lies; quay: at a quay
	if where == "dock":
		var o := d0
		var q: Vector2 = f.sea_end_of(dock, float(Hoist.cfg.ship_off))
		sp = {"at": q, "yaw": atan2(-o.y, o.x), "how": "deck", "id": sp.get("id", {}), "way": [q + Vector2(-o.y, o.x) * 24.0]}
		print("QA hoist: at the dock's end the water is %.1f m deep" % -PlotField.height(q.x, q.y))
	elif where == "quay":
		for i in 3:                                             # (the deeper the better, but it is the look that counts)
			var P: Dictionary = f.quays().look([Vector2(103, -38), Vector2(110.5, -37), Vector2(110.5, -21 + i * 2), Vector2(104, -21 + i * 2)])
			var why: String = f.quays().build(P)
			print("QA hoist: quay: %s" % ("built" if why == "" else why))
			if why == "":
				break
		f.finish_steps()
		for s in f.services:
			s.erase("site")
		f.refresh()
		sp = {"at": Vector2(114.45, -29.5), "yaw": 0.0, "how": "deck", "id": sp.get("id", {}), "way": [Vector2(114.45, -5.5)]}
		print("QA hoist: at the quay the water is %.1f m deep" % -PlotField.height(114.45, -29.5))
	var c: PackedVector2Array = hm._leg(sp, B._sea)
	var metres := BoatRoutes.length(c)
	var whole := metres / 3.2
	var lane := SailPace.ends(c, "lane", "lane")
	var day := float(Coin.cfg.rent.every_seconds)
	var stay := float(QA.arg("stay", "63"))
	var node: Node3D = PropKit.add(f, "leudo", Vector3(sp.at.x, 0, sp.at.y), rad_to_deg(float(sp.yaw)), "Afloat")
	node.name = "QA_leudo"
	node.set_meta(&"crew_key", "qa:leudo")
	if where == "pier":
		hm.tie(node, sp)
	var on := QA.arg("way", "off") == "on"                     # --way=on: it lies there from before the start (at home in the morning) and is loaded, then leaves
	f.float_boat.call(node)
	var cargo := {}
	for g in QA.arg("goods", "wine:20,salt:20").split(","):
		cargo[g.get_slice(":", 0)] = int(g.get_slice(":", 1))
	var berth := Transform3D(Basis(Vector3.UP, float(sp.yaw)), Vector3(sp.at.x, 0, sp.at.y))
	print("QA hoist: berth %s, way %.0f m in %.0f s" % [str(sp), metres, whole])
	var headless := DisplayServer.get_name() == "headless"
	if QA.has("cost"):
		await _cost(node, berth, cargo, stay)
		return
	for e in QA.arg("plan", "walk:-8:10:1").split(","):
		var v: String = e.get_slice(":", 0)
		var from := float(e.get_slice(":", 1))
		var to := float(e.get_slice(":", 2))
		var each := maxi(1, int(e.get_slice(":", 3)))
		var t := from - 3.0
		var n := 0
		var k := 0
		m.get_viewport().disable_3d = true
		while t < to:
			await m.get_tree().process_frame
			var when := QA.arg("when", "")                           # --when=morning: t = 0 is the day's beginning; --when=evening: it comes home in the dark, empty
			var start := {"morning": 0.0, "evening": 0.84 * day}.get(when, 40.0) as float
			Coin.clock = start + (t if when == "evening" else (maxf(0.0, t) if when == "morning" else fposmod(t, 60.0)))   # (so that the game's clock goes on: by it one sees that it is not paused)
			var dt: float = m.get_process_delta_time()
			t += dt
			f._sea_clock(dt)
			f._sea_real = dt
			f._sea_game = dt
			var doing := "back" if t < 0.0 and not on else ("" if t < stay else "out")   # (comes from the open sea to its berth, and goes back there)
			var gone := clampf((t + whole) / whole if t < 0.0 else (t - stay) / whole, 0.0, 1.0)
			var tf := berth
			if doing != "":
				var w := SeaLanes.along(c, 1.0 - smoothstep(0.0, 1.0, gone) if doing == "back" else smoothstep(0.0, 1.0, gone))
				var head: Vector2 = hm.heading(c, w.at, (w.heading as Vector2) * (-1.0 if t < 0.0 else 1.0), doing, sp, sp)
				tf = Transform3D(Basis(Vector3.UP, atan2(head.x, head.y)), Vector3(w.at.x, 0, w.at.y))
			if node.has_node("MooringLine"):
				node.get_node("MooringLine").visible = doing == ""
			f.move_boat.call(node, tf)
			SailingBoat.all = true
			HoistShow.all = true
			HoistShow.of(node, "qa:leudo").stow("on" if on else "off", cargo if (t < stay or on) and QA.arg("when", "") != "evening" else {})
			if f._sails(node, tf, doing == ""):
				f._under_sail(node, "qa:leudo", tf, doing, (t if t < stay else t - stay) / day, -whole / day if t < stay else 0.0, 0.0 if t < stay else whole / day, c, 0.12, Vector2(lane.x, lane.x))
			if doing == "":
				f._berthed(node, "qa:leudo", tf, t, stay, sp.how == "deck", not on)
			else:
				f._berthed(node, "qa:leudo", tf, INF, 0.0, false, false, f._sea_leg(t - stay if t >= stay else INF, -t if t < 0.0 else INF, sp))
			SailingBoat.all = false                                # (HoistShow.all stays: its show is drawn later in this frame, when the sea has moved the boat)
			var h := HoistShow.of(node, "qa:leudo")
			if t - dt < 0.0 and t >= 0.0:
				print("QA hoist: place %s, walk %s, plan %s" % [str(h.place), str(h.walk), str(h.plan)])
			_look(v, h, berth if v != "helm" else node.global_transform.orthonormalized(), stay)   # (helm: the camera rides with the boat)
			var shoot := t >= from and k % each == 0
			k += 1 if t >= from else 0
			if headless:
				if shoot:
					print("QA hoist: %s %.1f s: %d + %d men, walker %s" % [v, t, h.men(), node.get_meta(&"sailing").men() if node.has_meta(&"sailing") else 0, str(h.walker)])
				continue
			m.get_viewport().disable_3d = not shoot
			if shoot:
				await RenderingServer.frame_post_draw
				m.get_viewport().get_texture().get_image().save_jpg("%s/%s-%03d.jpg" % [out, v, n], 0.9)
				n += 1
		print("QA hoist: %s, %d pictures" % [v, n])


## --cost: what one leudo at its berth costs: the processor for each frame of the show; and, with a window, the picture with everything of the hoist (men,
## boards, ropes, plank) and without it, taking turns. For somebody who wants numbers, not for a film.
func _cost(node: Node3D, berth: Transform3D, cargo: Dictionary, stay: float) -> void:
	var cam: Camera3D = m.get_viewport().get_camera_3d()
	f.move_boat.call(node, berth)
	var h := HoistShow.of(node, "qa:leudo")
	h.stow("off", cargo)
	while not HoistShow._read():
		await m.get_tree().process_frame
	f._berthed(node, "qa:leudo", berth, 0.0, stay, true, false)
	_look("close", h, berth, stay)
	for i in 3:
		await m.get_tree().process_frame
	f._sea_fast = 1.0
	for e in [["during the lifts", 5.0, 40.0, true], ["at rest, or from outside the picture's edge", 5.0, 40.0, false], ["out of the picture", 5.0, 40.0, null]]:
		HoistShow.all = e[3] == true
		var planes: Array = cam.get_frustum()
		var eye: Vector3 = cam.global_position + (Vector3(0, 0, 5000) if e[3] == null else Vector3.ZERO)
		var t1 := Time.get_ticks_usec()
		for i in 2000:
			h.berth(berth, lerpf(e[1], e[2], i / 2000.0), stay, 1.0 if e[3] == true else 20.0, true, planes, eye, f.feet())
		print("QA hoist: cost: one leudo %s: %.1f millionths of a second a frame" % [e[0], (Time.get_ticks_usec() - t1) / 2000.0])
	if DisplayServer.get_name() == "headless":
		return
	HoistShow.all = true
	var vp: RID = m.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	Engine.time_scale = 0.0
	for v in ["close", "40m", "150m"]:
		_look(v, h, berth, stay)
		h.berth(berth, 9.0, stay, 1.0, true, cam.get_frustum(), cam.global_position, f.feet())
		var mine: Array = []
		for c in node.get_children():                           # (what the hoist hangs on the boat; the boat's own things were there before)
			if c in [h.mate, h.guide, h.hand, h.plank] or c in h._rig.values() or h.off.any(func(q): return q.node == c):
				if c.visible:
					mine.append(c)
		var sums := {true: [], false: []}
		var calls := {}
		for turn in 8:
			var with: bool = turn % 4 in [0, 3]
			for c in mine:
				c.visible = with
			for i in 4:
				await RenderingServer.frame_post_draw
				if i > 0:
					sums[with].append(RenderingServer.viewport_get_measured_render_time_gpu(vp) + RenderingServer.viewport_get_measured_render_time_cpu(vp))
			calls[with] = [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
		for c in mine:
			c.visible = true
		for k in sums:
			sums[k].sort()
		print("QA hoist: cost: %s: without %.1f ms, with %.1f ms (the middle of %d pictures, in turns); draw calls %d and %d, triangles %d and %d; %d things" % [v, sums[false][sums[false].size() / 2], sums[true][sums[true].size() / 2], sums[true].size(),
			calls[false][0], calls[true][0], calls[false][1], calls[true][1], mine.size()])


func _look(v: String, h: HoistShow, berth: Transform3D, _stay: float) -> void:
	var side: float = h.place.get("side", 1.0)
	var V: Array = {"close": [128.0, -14.0, 13.0, Vector3(3.0 * side, 2.2, 2.0)], "deck": [150.0, -30.0, 9.0, Vector3(0.3 * side, 2.0, 2.6)], "pier": [60.0, -14.0, 8.0, Vector3(4.6 * side, 2.0, 2.6)],
		"helm": [50.0, -20.0, 6.0, Vector3(0.0, 1.8, -5.9)], "up": [205.0, -24.0, 11.0, Vector3(0.0, 1.6, -4.3)], "tiller": [55.0, -22.0, 8.0, Vector3(0.0, 1.8, -5.6)], "walk": [60.0, -20.0, 14.0, Vector3(2.4 * side, 1.6, -1.5)], "low": [115.0, -4.0, 30.0, Vector3(2.0 * side, 4.0, 1.0)], "40m": [120.0, -30.0, 40.0, Vector3(1.0 * side, 1.5, 1.0)], "150m": [120.0, -40.0, 150.0, Vector3(1.0 * side, 1.5, 1.0)]}[v]
	QA.look(m, berth * (V[3] as Vector3), rad_to_deg(berth.basis.get_euler().y) + float(V[0]) * side, V[1], V[2], 45.0)


## A pier that reaches deep water in each town: a leudo ties up at no other (routes.json: 3.5 m). Every pier there is gets longer; a town without one gets one
## beside its dock.
func _piers(n: int) -> void:
	for tid in Towns.ids():
		var dock = null
		var has := false
		for s in f.services:
			if int(s.get("town", 0)) == tid and not s.has("site"):
				if str(s.kind) == "pier":
					s["n"] = n
					has = true
				elif str(s.kind) == "dock":
					dock = s
		if dock != null and not has:
			var d: Vector2 = (dock.dir as Vector2).normalized()
			f.services.append({"kind": "pier", "at": (dock.at as Vector2) + d.orthogonal() * float(QA.arg("beside", "26")), "dir": d, "n": n, "town": tid, "y": f.height((dock.at as Vector2).x, (dock.at as Vector2).y) if not dock.has("y") else dock.y})
	if QA.has("nodockhouse"):
		f.services = f.services.filter(func(s): return str(s.kind) != "dockhouse")
	f.refresh()


# ---- a day in numbers

## [name, node, key] of every boat that carries goods.
func _boats() -> Array:
	var out := []
	for e in [[f._route_boats, "route"], [f._outpost_boats, "outpost"], [f._voyage_boats, "voyage"], [f._trade_ships, "ship"]]:
		for k in e[0]:
			if is_instance_valid(e[0][k]) and BigBoats.is_new(e[0][k]) and not SailGozzo.has(str(e[0][k].get_meta(&"big_boat"))):
				out.append(["%s:%s" % [e[1], str(k)], e[0][k]])
	return out


func _says(b: Node3D) -> String:
	var h: HoistShow = b.get_meta(&"hoist")
	var t := "at (%.1f, %.1f): %d men, " % [b.position.x, b.position.z, h.men()]
	for e in [["off", h.off], ["on", h.put_on]]:
		t += "%s %s " % [e[0], ", ".join(e[1].map(func(q): return "%s %s (%.2f %.2f %.2f)" % [q.g.good, q.is, q.node.global_position.x - b.position.x, q.node.position.y if q.is == "boat" else 0.0, q.node.global_position.z - b.position.z]))]
	if h._rig.has("hook") and h._rig.hook.visible:
		t += "hook %.2f %.2f " % [h._rig.hook.global_position.x - b.position.x, h._rig.hook.global_position.z - b.position.z]
	return t + ("walks %s" % str(h.walker) if not h.walker.is_empty() else "")


func _count() -> void:
	SailingBoat.all = true
	HoistShow.all = true
	Growth.speed = QA.arg("qaspeed", "slow")
	for i in 5:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	if QA.has("at"):
		Growth.speed = "paused"
		for i in 3:
			await m.get_tree().process_frame
		for e in _boats():
			if e[1].has_meta(&"hoist"):
				print("QA hoist: loaded %.2f h, %s %s" % [f.live_hour(), e[0], _says(e[1])])
		return
	if QA.has("more"):
		var S = load("res://tests/qa/sailing.gd").new()
		S.m = m
		S.f = f
		_piers(int(QA.arg("joints", "14")))
		S._more()
		f.moorings().version = -1 if "version" in f.moorings() else 0
		for tid in Towns.ids():
			var p := TradePost.of(Towns.book(tid))
			if (p.get("import", {}) as Dictionary).is_empty():
				p["import"] = {"salt": 5}
			if (p.get("export", {}) as Dictionary).is_empty():
				p["export"] = {"wine": 5}
	if QA.has("turned"):                                       # the first route the other way round: its home is a pier with deep water, so it is loaded there in the morning
		var r0: Dictionary = Routes.list.filter(func(r): return not Routes.is_land(r))[0]
		var a = r0.from
		r0.from = r0.to
		r0.to = a
		f.moorings().refresh()
		await m.get_tree().process_frame
	for r in Routes.list:
		if not Routes.is_land(r):
			print("QA hoist: route %d, %s, %s; berths %s, %s" % [int(r.id), r.boat, r.good, f.moorings().spot("route:%d" % int(r.id)).get("how", "-"), f.moorings().spot("visit:%d" % int(r.id)).get("how", "-")])
	m.get_node("UI").visible = false
	f.get_node("PlotUI").visible = false
	if m.sea_map:
		m.sea_map.visible = false
	var probe := Probe.new()
	probe.q = self
	probe.process_priority = 60
	m.add_child(probe)
	var day := float(Coin.cfg.rent.every_seconds)
	var from: int = Records.today
	var t0 := Coin.clock
	var frames := 0
	var bad := {}
	var was := {}
	var hist := {}
	var us := 0
	var said := false
	var loads := {}                                            # load -> where it was in the frame before
	var most := {}
	while frames < 60000 and not (Records.today > from and f.day_phase() > maxf(0.16, t0 / day - floorf(t0 / day)) and f.day_phase() < 0.9):   # (a whole day and the next morning: only then do the boats put in by --more lie at home as they should)
		await m.get_tree().process_frame
		frames += 1
		var ph: float = f.day_phase()
		if QA.has("more"):                                        # (a good load, whatever the town could spare)
			for r in Routes.list:
				r.last = 45 if int(r.id) % 2 == 1 else 20
		for e in _boats():
			if e[0] == QA.arg("near", "route:1"):                    # (the sea tips only boats near the picture)
				QA.look(m, e[1].global_position, 120.0, -28.0, 40.0, 45.0)
			var b: Node3D = e[1]
			if not b.has_meta(&"hoist"):
				_fault(bad, e[0], "no crew at all", ph)
				continue
			var h: HoistShow = b.get_meta(&"hoist")
			var s: SailingBoat = b.get_meta(&"sailing") if b.has_meta(&"sailing") else null
			var sails: bool = h._done == -2
			var n: int = h.men() + (s.men() if s != null else 0)
			var want := 3 if h.kind == "leudo" else 2
			var key := "%s %s %s: %d men" % [h.kind, e[0].get_slice(":", 0), "under way" if sails else "berth", n]
			hist[key] = int(hist.get(key, 0)) + 1
			if not sails and (h.below.size() > 0 or not h.walker.is_empty() or (h.mouth != null and h.mouth.visible)):
				want = n                                           # (they are coming up, or going below: looked at one by one, further down)
			if not sails and n == 0 and (f.day_phase() * day >= f._second_of(float(Hoist.cfg.day[1])) or f.day_phase() * day < 2.0):
				want = 0
			if n != want and frames > 10:
				_fault(bad, e[0], "%s %d men instead of %d" % ["under way" if sails else "at its berth", n, want], ph)
			var W := Hoist.at(h.plan, 0.0) if not h.plan.is_empty() else {}
			var now := "%s%s" % ["sea" if sails else "berth", "" if W.is_empty() or h.plan.parts.is_empty() else " %d off %d on, %.1f s, side %s, plank %s, walk %s" % [h.plan.off, h.plan.on, h.plan.whole, str(h.place.side), str(h.place.get("plank", "none")), str(h.walk)]]
			if now != was.get(e[0], ""):
				was[e[0]] = now
				print("QA hoist: %.3f %.2f h %s (%s) %s | %s" % [ph, f.live_hour(), e[0], h.kind, now, _says(b) if QA.has("say") else "%d men" % n])
			# does somebody come or go out of nothing? Every man's place now against the frame before.
			var here := _where(h, s)
			if h.has_meta(&"qa_men"):
				var old: Array = h.get_meta(&"qa_men")
				var step := maxf(1.45, 4.0 * m.get_process_delta_time() * (1.0 if f._sea_fast < 1.5 else 2.0))
				for way in 2:
					for p: Vector3 in [here, old][way]:
						var near := INF
						for q in [old, here][way]:
							near = minf(near, p.distance_to(q))
						if near > step and not _at_mouth(h, p):
							_fault(bad, e[0], ["a man comes out of nothing", "a man vanishes"][way] + (" at a berth" if not sails else " at sea"), ph)
							if QA.has("say"):
								print("QA hoist: %.4f %s: %s, %s; %d men before, %d now, up %s bed %s" % [ph, e[0], ["comes", "vanishes"][way], str(p), old.size(), here.size(), str(h._up), str(h._bed)])
			h.set_meta(&"qa_men", here)
			# does a load get aboard, or ashore, without a lift?
			for g in h.off + h.put_on:
				var is_: String = g.is
				var id_: int = g.node.get_instance_id()
				if loads.has(id_) and loads[id_] != is_ and is_ != "hangs" and loads[id_] != "hangs" and h._last > 0.0 and not sails and f._sea_fast < 1.5:
					_fault(bad, e[0], "a load goes from %s to %s without a lift" % [loads[id_], is_], ph)
				loads[id_] = is_
			most[e[0]] = maxi(int(most.get(e[0], 0)), here.size())
		if QA.arg("saveat") != "" and not said and ph >= float(QA.arg("saveat")) and (Records.today > from or not QA.has("tomorrow")):
			said = true
			f.save_game("hoistmid")
			Growth.speed = "paused"
			for i in 3:
				await m.get_tree().process_frame
			for e in _boats():
				print("QA hoist: saved %.2f h, %s %s" % [f.live_hour(), e[0], _says(e[1])])
			return
	print("QA hoist: %d frames" % frames)
	for k in f.moorings().spots:
		var q: Dictionary = f.moorings().spots[k]
		if str(k).get_slice(":", 0) in ["route", "visit", "outpost", "idle", "load", "town"]:
			print("QA hoist: berth %s: %s at %s" % [k, q.get("how", "-"), str(q.get("at", "-"))])
	for sv in f.services:
		if str(sv.kind) in ["dock", "pier", "quay", "dockhouse"]:
			print("QA hoist: town %d %s at %s, %.1f m, n %s, dir %s%s" % [int(sv.get("town", 0)), sv.kind, str(sv.at), f.dock_reach(sv) if sv.kind != "dockhouse" else 0.0, str(sv.get("n", "-")), str(sv.get("dir", "-")), " (being built)" if sv.has("site") else ""])
	for k in hist:
		print("QA hoist:   %s in %d frames" % [k, hist[k]])
	for k in probe.seen:
		var a: Array = probe.seen[k]
		a.sort()
		print("QA hoist: PLACES %s: %d frames; least %.2f, middle %.2f, most %.2f" % [k, a.size(), a[0], a[a.size() / 2], a[-1]])
	bad.merge(probe.bad)
	print("QA hoist: %d kinds of fault" % bad.size())
	for k in bad:
		print("QA hoist: FAULT %s, first at %.3f, %d frames" % [k, bad[k][0], bad[k][1]])


## Is this spot of a man (in the boat's frame) in the opening he comes up through from below deck?
func _at_mouth(h: HoistShow, p: Vector3) -> bool:
	var a: Array = Hoist.cfg.up[h.kind].tiller[0]
	var b: Array = Hoist.cfg.up[h.kind].tiller[1]
	return h.mouth != null and Vector2(p.x, p.z).distance_to(Vector2(a[0], (float(a[2]) + float(b[2])) * 0.5)) < 0.9


func _fault(bad: Dictionary, who: String, what: String, ph: float) -> void:
	var k := who + ": " + what
	if not bad.has(k):
		bad[k] = [ph, 0]
	bad[k][1] += 1


## Every man of the boat to be seen, in the frame of the boat.
func _where(h: HoistShow, s: SailingBoat) -> Array:
	var out := []
	var inv := h.boat.global_transform.affine_inverse()
	for x in [h.mate, h.guide, h.hand, h.helm, h.sitter] + ([s.helmsman, s.hand] if s != null else []):
		if x != null and x.visible and (x == h.helm or (s != null and x == s.helmsman)) and h.sits_at != Vector3.INF:
			out.append(h.sits_at)                                # (he sits down or gets up: his node is not where he is)
		elif x != null and x.visible and (x == h.helm or (s != null and x == s.helmsman)):
			var seat := HoistShow.CrewPlay.station(h.kind, "tiller").origin
			out.append(seat + Vector3(-0.17, 0.0, 1.37))          # (he sits beside the tiller, not where his node is)
		elif x != null and x.visible:
			out.append(inv * x.global_position)
	for w in ([h.walker] if not h.walker.is_empty() else []) + h.below:
		out.append(inv * (w.at as Vector3))
	return out


## Looks last in every frame, when the sea has moved the boats and everything is drawn: is each thing where the leaning boat is?
class Probe extends Node:
	const FINE := 0.05
	var q
	var bad := {}
	var seen := {}

	func note(k: String, v: float) -> void:
		if not seen.has(k):
			seen[k] = []
		seen[k].append(v)

	func _process(_delta: float) -> void:
		for e in q._boats():
			var b: Node3D = e[1]
			if not b.has_meta(&"hoist"):
				continue
			var h: HoistShow = b.get_meta(&"hoist")
			var T := b.global_transform
			var tip := rad_to_deg(T.basis.y.angle_to(Vector3.UP))
			if tip < 0.01:
				continue
			var ph: float = q.f.day_phase()
			var where := "at sea" if h._done == -2 else "at a berth"
			note("the boat leans, degrees, " + where, tip)
			note("it lies higher or lower than still water, metres, " + where, absf(T.origin.y))
			if h._rig.has("block") and h._rig.block.visible:
				var B := Hoist.v3(Hoist.cfg.block)
				var off := (T * Vector3(B.x * h._side, B.y, B.z)).distance_to(h._rig.block.global_position)
				note("the block from its place under the mast's head, metres, " + where, off)
				if off > FINE:
					q._fault(bad, e[0], "the block is not under the mast's head, " + where, ph)
			for c in ([h.walker] if not h.walker.is_empty() else []) + h.below:
				if c.get("deck") != null:
					var off := (T * (c.deck as Vector3)).distance_to(c.at)
					note("a walker from his spot on the deck, metres", off)
					if off > FINE:
						q._fault(bad, e[0], "a man walks beside the deck", ph)
			if not HoistShow.crews.is_empty():
				q._fault(bad, e[0], "those who walk were not drawn in this frame", ph)
			if h.plank != null and h.plank.visible and h.place.has("plank") and h.walk.size() > 0 and h._last / maxf(1.0, h._pace) > 1.0 and h._done != -2:
				var P: Dictionary = Hoist.cfg.walk.plank
				var off := h.plank.global_position.distance_to(T * Vector3(float(P["in"]) * h.place.side, P.in_y, h.place.plank))
				note("the plank's inner end from its spot on deck, metres", off)
				if off > FINE:
					q._fault(bad, e[0], "the plank does not rest on deck", ph)
			for g in h.off + h.put_on:
				if g.is != "hangs":
					continue
				var L := T.affine_inverse() * (g.node as Node3D).global_transform
				var low := INF
				var wide := 0.0
				for x: float in [-0.5, 0.5]:
					for z: float in [-0.5, 0.5]:
						var p := L * Vector3(x * float(Hoist.cfg.board[0]), 0.0, z * float(Hoist.cfg.board[1]))
						low = minf(low, p.y)
						wide = maxf(wide, absf(p.x))
				if absf(L.origin.x) < 1.1:
					note("a hanging load over the hatch, metres", low - float(Hoist.cfg.hatch))
					if low < float(Hoist.cfg.hatch) - FINE:
						q._fault(bad, e[0], "a load sinks into the hatch", ph)
				elif wide > 2.0 and absf(L.origin.x) < 3.2:
					note("a load over the boat's side, metres above the hatch's height", low - float(Hoist.cfg.hatch))
