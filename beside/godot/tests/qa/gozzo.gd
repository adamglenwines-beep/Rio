extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## H1: the fishing families' boats in a late save (--qasave=<slot>): pictures of them rowing, fishing, moored, on the beach and by night with
## the lamp, each from the same place with the new boat and the old (--oldgozzo). Without a save: a new town with a dock and --fleet=18 boats.
##   godot --path godot ... -- --play --qa=res://tests/qa/gozzo.gd --qasave=late --out=/tmp/x [--only=row-side,fish] [--oldgozzo]
## --list: only what boats there are, and a whole day of theirs looked through (no window needed); --time: what they cost, old and new in turn;
## --water: the boats, ropes and blades in the swell, in numbers (no window); --both: every picture with the new boat and then the old one, in one run. --boats=row:3,fish:7 : take those boats, by number.

var f
var m
var _lamp := false
var _fleet := 0
var _spots := {}


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	QA.prep(m, 13.0)
	if QA.arg("qasave") == "":
		_harbour(int(QA.arg("fleet", "18")))
	for i in 8:
		await m.get_tree().process_frame
	if QA.has("list"):
		await _list()
	elif QA.has("water"):
		await _water()
	elif QA.has("time"):
		await _time()
	else:
		await _pictures(QA.arg("out", "/tmp/gozzo"))
	print("QA gozzo: done")
	m.get_tree().quit()


## Without a save: a well and a dock in the port's cove, and so many fishing boats that belong to nobody, each where the harbour master puts it.
func _harbour(n: int) -> void:
	f.new_game()
	f.place_service("fountain", Vector2(66, -66))
	for k in ["stone", "wood"]:
		Towns.book(0).stock[k] = 500
	Towns.book(0).purse = 5000
	for q in [Vector2(76, -86), Vector2(84, -84), Vector2(90, -70), Vector2(80, -96)]:
		var why: String = f.place_service("dock", f.place_spot("dock", q))
		if why == "":
			break
		print("QA gozzo: a dock at %s: %s" % [str(q), why])
	f.refresh()
	f.finish_steps()
	for s in f.services:
		s.erase("site")
	f.refresh()
	_fleet = n
	_draw_fleet()


## (again after the switch: the game itself knows of no fishing families here)
func _draw_fleet() -> void:
	if _fleet == 0:
		return
	var hm = f.moorings()
	hm.refresh()
	hm._solids = hm._solid_things()
	var list := []
	for i in _fleet:
		list.append(Mooring._boat("fish:qa%d:0" % i, "gozzo", 0, Vector2(66, -66), Vector2(66, -66), 160.0))
	if _spots.is_empty():                                    # the town's own boats choose first, as in the game: else two lie in one place
		list = hm.boats() + list
		for i in list.size():
			list[i]["i"] = i
		_spots = HarbourMaster.allot(list, hm.world(), {})
		hm.version += 1
	hm.spots.merge(_spots, true)
	for c in f.boats_node.get_children():
		f.boats_node.remove_child(c)
		c.free()
	hm.draw_buoys(f)
	var hulls: Array = Trades.cfg.boats.hulls
	for i in _fleet:
		var sp: Dictionary = hm.spot("fish:qa%d:0" % i)
		if not sp.is_empty():
			f._fishing_boat("fish:qa%d:0" % i, sp, "qa%d" % i, false, i == _fleet * 3 / 4, hulls[i % hulls.size()], i)


func _switch(new: bool) -> void:
	StoneRun.set_on("gozzo", new)
	m._stone_switched("gozzo")
	_draw_fleet()


func _boats() -> Array:
	return f.boats_node.get_children().filter(func(b): return not b.is_queued_for_deletion() and str(b.get_meta("place", "fish:")).begins_with("fish:") and not str(b.name).begins_with("tartana"))


func _how(b: Node3D) -> String:
	if b.has_meta("place"):
		var key := str(b.get_meta("place"))
		return str((_spots[key] if _spots.has(key) else f.moorings().spot(key)).get("how", "?"))
	return "ramp" if b.has_meta("ramp") else "?"


## Set the boats to this part of the day (0 = dawn), the sun left alone.
func _clock(phase: float) -> void:
	Coin.clock = phase * float(Coin.cfg.rent.every_seconds)
	f._sail_boats()


func _phase(hour: float) -> float:
	var D: Dictionary = Coin.cfg.day
	return (hour - float(D.dawn_hour)) / (float(D.dusk_hour) - float(D.dawn_hour)) * float(D.night_from)


## The part of the day in which the boats are on their way out ("row") or lie fishing ("fish").
func _when(what: String) -> float:
	if FishingDay.on():                                        # each boat has hours of its own: the minute at which most of them do it
		var best := 0.0
		var most := -1
		f.fishing_day().look()
		for k in 200:
			var p := k / 200.0
			var n := 0
			for b in _boats():
				var S: Dictionary = f.boat_hours(b, f.fish_hours())
				if not S.is_empty() and not b.has_meta("night"):
					var from: float = lerpf(S.out_from, S.out_to, 0.2) if what == "row" else float(S.out_to)
					var to: float = lerpf(S.out_from, S.out_to, 0.8) if what == "row" else float(S.back_from)
					n += 1 if p >= from and p <= to else 0
			if n > most:
				most = n
				best = p
		return best
	var F := LiveFish.fishing_hours()
	var dawn := float(Coin.cfg.day.dawn_hour)
	return _phase(lerpf(dawn, float(F.from), 0.65) if what == "row" else (float(F.from) + float(F.to)) * 0.5)


func _list() -> void:
	var bs := _boats()
	for i in bs.size():
		print("QA boat %d: %s at %s, %s%s%s, way %.0f m" % [i, bs[i].name, str((bs[i].get_meta("home") as Vector2).snapped(Vector2(1, 1))), _how(bs[i]), ", by night" if bs[i].has_meta("night") else "", "" if bool(bs[i].get_meta("sails")) else ", never sails",
			(bs[i].get_meta("home") as Vector2).distance_to(bs[i].get_meta("spot"))])
	if not GozzoNew.on():
		return
	var bad := 0
	var most := 0
	for k in 421:
		_clock(k / 420.0)
		var out := 0
		for b: Node3D in bs:
			var g: GozzoNew = b.get_meta("crew")
			var home: Vector2 = b.get_meta("home")
			var away: bool = Vector2(b.position.x, b.position.z).distance_to(home) > 0.3 if not b.has_meta("ramp") else float(b.get_meta("ramp_u", 0.0)) >= 1.0 and Vector2(b.position.x, b.position.z).distance_to(home) > 0.3   # (nobody is seen while it slides on the land)
			out += 1 if g.man.visible else 0
			if away and not g.man.visible or g.man.visible != g.child.visible or g.man.visible == g.laid.visible:
				bad += 1
				print("QA FAIL: boat %s at %.3f of the day: away %s, crew %s, child %s, oars laid in %s" % [b.name, k / 420.0, str(away), str(g.man.visible), str(g.child.visible), str(g.laid.visible)])
		most = maxi(most, out)
	print("QA gozzo: %d boats, at most %d crews out at once; %d faults in a day" % [bs.size(), most, bad])


## --water: a minute and a half of swell at the harbour, looked through (no window needed): no two boats in one place, how near a bow comes to
## its deck, whether each rope still ends where it is tied, and how far a blade lies from the depth it is meant to have.
func _water() -> void:
	var sea: Sea = m.valley_sea
	f._moored_t = 1.0
	f._draw_moored(0.0)
	await m.get_tree().process_frame
	_clock(_phase(12.5))
	var all := []
	for n in [f.boats_node, f.moored_node]:
		for b in (n.get_children() if n != null else []):
			if not b.is_queued_for_deletion() and b.has_meta("place"):
				all.append(b)
	var bad := 0
	for i in all.size():
		for j in i:
			var pi: Dictionary = f.moorings().spot(str(all[i].get_meta("place")))
			var pj: Dictionary = f.moorings().spot(str(all[j].get_meta("place")))
			if not (pi.get("poly", []) as Array).is_empty() and not (pj.get("poly", []) as Array).is_empty() and not Geometry2D.intersect_polygons(PackedVector2Array(pi.poly), PackedVector2Array(pj.poly)).is_empty():
				bad += 1
				print("QA FAIL: %s lies in %s" % [all[i].get_meta("place"), all[j].get_meta("place")])
	print("QA water: %d boats at rest, %d of them inside another" % [all.size(), bad])
	var eye: Camera3D = m.get_viewport().get_camera_3d()
	var decks := all.filter(func(b): return _how(b) == "deck" and b.has_meta("gozzo_new"))
	var gap := INF
	var high := 0.0
	var tip := 0.0
	for k in 180:
		Sea._clock += 0.5
		for b: Node3D in decks:
			if k % 20 == 0:
				eye.global_position = b.position + Vector3(0, 60, 30)
				eye.look_at(b.position)
			var e: Dictionary = sea.floats.filter(func(q): return q.node == b)[0]
			sea._process(0.0)
			var bow := b.global_transform * Vector3(0, 1.3, 3.41)
			var sp: Dictionary = f.moorings().spot(str(b.get_meta("place")))
			var L := Vector2(sp.foot.x, sp.foot.y) + (sp.tie[0][1] as Vector2) * 1.0
			var d: Vector2 = (sp.tie[0][1] as Vector2).normalized()
			gap = minf(gap, (Vector2(bow.x, bow.z) - L).dot(d) - 0.1)
			high = maxf(high, absf(b.position.y))
			tip = maxf(tip, absf(rad_to_deg(float(e.pitch))))
			if k % 45 == 0 and b == decks[0]:
				print("QA water: at %d s %s lies %.2f m up, bow %.2f m over still water" % [k / 2, b.name, b.position.y, bow.y])
	print("QA water: %d gozzi at a deck over 90 s: a bow comes no nearer than %.2f m to its deck; the boats go up or down by at most %.2f m and tip %.1f degrees" % [decks.size(), gap, high, tip])
	# the men rowing: how high the water is at each blade against the boat's own waterline, over a minute
	_clock(_when("row"))
	var was := 0.0
	var now := 0.0
	var n := 0
	for b: Node3D in _boats():
		var g: GozzoNew = b.get_meta("crew")
		if not g.man.visible or g.rowing.out < 1.0:
			continue
		eye.global_position = b.position + Vector3(0, 60, 30)
		eye.look_at(b.position)
		for k in 60:
			Sea._clock += 1.0
			g.rowing.phase = fposmod(k * 0.13, 1.0)
			g._show()
			sea._process(0.0)
			for side in 2:
				var t: Vector3 = GozzoNew._tips[g._shown].lerp(GozzoNew._tips[(g._shown + 1) % GozzoNew._tips.size()], g._on)
				var p := b.global_transform * Vector3(t.x if side == 0 else -t.x, t.y, t.z)
				var off := sea.height_at(Vector2(p.x, p.z)) + t.y - p.y
				was = maxf(was, absf(off))
				now = maxf(now, absf(off - g._dip[side]))
				n += 1
	eye.global_position = Vector3(76, 45, -60)
	eye.look_at(Vector3(76, 0, -90))
	sea._process(0.0)
	var t0 := Time.get_ticks_usec()
	for k in 300:
		Sea._clock += 0.016
		sea.after.call()
	print("QA water: buoys, ropes and blades take %.0f us a frame (%d boats)" % [(Time.get_ticks_usec() - t0) / 300.0, _boats().size()])
	print("QA water: %d looks at a blade: without the dip it would lie up to %.2f m from where the stroke wants it, with it %.2f m" % [n, was, now])


## The boat of this kind with the most open water round it now.
func _choose(what: String, fits: Callable) -> Node3D:
	var bs := _boats()
	for e in QA.arg("boats").split(",", false):
		if e.get_slice(":", 0) == what:
			return bs[int(e.get_slice(":", 1))]
	var best: Node3D = null
	var bd := -INF
	for b: Node3D in bs:
		if not fits.call(b):
			continue
		var d := 60.0
		for o: Node3D in bs:
			if o != b:
				d = minf(d, o.position.distance_to(b.position))
		for k in 16:
			var q := Vector2(b.position.x, b.position.z) + Vector2.from_angle(TAU * k / 16.0) * 14.0
			d -= 2.0 if PlotField.height(q.x, q.y) > -0.5 else 0.0
		if d > bd:
			bd = d
			best = b
	return best


func _pictures(out: String) -> void:
	var day := func(b): return not b.has_meta("night") and bool(b.get_meta("sails"))
	var sets := [
		["row", _when("row"), 13.0, day, [["side", 80.0, -20.0, 9.5], ["stern", 158.0, -30.0, 6.5], ["above", 90.0, -72.0, 10.0], ["40m", 120.0, -35.0, 40.0], ["140m", 120.0, -40.0, 140.0]]],
		["fish", _when("fish"), 13.0, day, [["side", 110.0, -24.0, 9.0], ["40m", 120.0, -35.0, 40.0]]],
		["moored", _phase(12.5), 13.0, func(b): return _how(b) == "deck", [["pier", 150.0, -34.0, 9.0], ["above", 90.0, -80.0, 12.0], ["40m", 120.0, -35.0, 40.0]]],
		["buoy", _phase(12.5), 13.0, func(b): return _how(b) == "buoy", [["side", 60.0, -30.0, 9.0]]],
		["beach", _phase(12.5), 13.0, func(b): return _how(b) in ["beach", "ramp"], [["side", 60.0, -30.0, 9.0], ["40m", 120.0, -35.0, 40.0]]],
		["night", 0.945, 21.5, func(b): return b.has_meta("night") and bool(b.get_meta("sails")), [["side", 60.0, -24.0, 8.0], ["40m", 120.0, -35.0, 40.0]]]]
	if not _boats().any(func(b): return b.has_meta("night") and bool(b.get_meta("sails"))):   # nobody fishes for anchovies in this save: hand a day boat the lamp
		_lamp = true
	var ways := [GozzoNew.on()] if not QA.has("both") else [true, false]
	for s in sets:
		for new in ways:
			if new != GozzoNew.on():
				_switch(new)
				await m.get_tree().process_frame
			if _lamp and s[0] == "night":
				var nb := _choose("row", day)
				nb.set_meta("night", true)
				f._rig_lampara(nb)
			if _boats().is_empty():                                  # (the game drew its own again: none here)
				_draw_fleet()
			_clock(float(s[1]))
			m._set_time(float(s[2]))
			var b := _choose(s[0], s[3])
			if b == null:
				print("QA gozzo: no boat for ", s[0], " among ", _boats().map(func(q): return "%s %s %s" % [_how(q), str(q.has_meta("night")), str(q.get_meta("sails"))]))
				continue
			var yaw := rad_to_deg(b.transform.basis.get_euler().y)
			for v in s[4]:
				for ph in ([0.02, 0.15, 0.30, 0.62] if s[0] == "row" and v[0] in ["side", "stern"] and new else [0.30]):
					var name := "%s-%s" % [s[0], v[0]] + ("-%02d" % roundi(ph * 100) if ph != 0.30 else "")
					if QA.arg("only") != "" and not name in QA.arg("only").split(",") and not s[0] in QA.arg("only").split(","):
						continue
					if new and s[0] == "row":
						var g: GozzoNew = b.get_meta("crew")
						g.rowing.out = 1.0
						g.rowing.phase = ph
						g._show()
					QA.look(m, Vector3(b.position.x, maxf(b.position.y, 0.0) + 0.4, b.position.z), yaw + float(v[1]), float(v[2]), float(v[3]), 45.0)
					await QA.snap(m, "%s/%s%s.png" % [out, name, "" if new else "-old"], 8)
					print("QA view %s %s: %s at %s, %s" % [name, "new" if new else "old", b.name, str(b.position.snapped(Vector3(0.1, 0.1, 0.1))), _count()])


func _count() -> String:
	return "%d draw calls, %d triangles" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]


## Old and new taking turns, all day boats out: the whole frame, and the script's own part of it (the boats moved 300 times).
func _time() -> void:
	var t := {}
	for turn in int(QA.arg("turns", "4")):
		for new in [true, false]:
			_switch(new)
			var bs := _boats()
			var mid := Vector3.ZERO
			_clock(_when("row"))
			for b in bs:
				mid += b.position / bs.size()
			for v in [["near", 45.0], ["usual", 140.0]]:
				var b := _choose("row", func(q): return not q.has_meta("night") and bool(q.get_meta("sails")))
				QA.look(m, Vector3(b.position.x, 0.0, b.position.z), 120.0, -38.0, v[1])
				for k in 4:
					await m.get_tree().process_frame
				var fr := []
				for k in int(QA.arg("frames", "9")):
					Coin.clock += 0.02                                # the boats move: a frame of play
					var t0 := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					await m.get_tree().process_frame
					fr.append((Time.get_ticks_usec() - t0) / 1000.0)
				fr.sort()
				var key := "%s %s" % [v[0], "new" if new else "old"]
				(t.get_or_add(key, []) as Array).append(fr[fr.size() / 2])
				if turn == 0:
					print("QA count %s: %s" % [key, _count()])
			var t1 := Time.get_ticks_usec()
			for k in 300:
				Coin.clock += 0.02
				f._sail_boats()
			(t.get_or_add("script %s" % ("new" if new else "old"), []) as Array).append((Time.get_ticks_usec() - t1) / 300.0)
			if new:                                                  # the crews alone, at 60 frames a second and 1.4 m/s (the line above jumps a slow machine's whole frame each time)
				var gs := _boats().map(func(b): return b.get_meta("crew")).filter(func(g): return g.rowing.aboard)
				var home := Vector2(-60, 0)
				var t2 := Time.get_ticks_usec()
				for k in 300:
					for g: GozzoNew in gs:
						g.sail("out", Vector2(0.0, k * 1.4 / 60.0), 0.0, home, 1.0 / 60.0)
				(t.get_or_add("script, %d crews alone" % gs.size(), []) as Array).append((Time.get_ticks_usec() - t2) / 300.0)
	for k in t:
		var a: Array = t[k]
		print("QA time %s: %s; mean %.2f %s" % [k, str(a.map(func(x): return snappedf(x, 0.1))), (a.duplicate() as Array).reduce(func(x, y): return x + y) / a.size(), "us a frame" if k.begins_with("script") else "ms"])
