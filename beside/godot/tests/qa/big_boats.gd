extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## T1: the new tartana and leudo in a small new town with a dock (no save needed): under sail on open water, tied up, loaded, and gozzo, tartana and
## leudo side by side; each close, from 40 m and from Adam's usual height (150 m), and from the same place with the old boats (--oldbigboats).
##   godot --path godot ... -- --play --qa=res://tests/qa/big_boats.gd --out=/tmp/x [--only=tartana-sea,family-40m] [--ways=new|old|both] [--hour=13]
## --list: triangles, parts and materials of each boat, old and new (no window needed); --time: what a small fleet costs, old and new in turn.
## --day: the big boats of a late save through one day, every change written down: sail, load, fast or loose (no window needed):
##   godot --headless --fixed-fps 5 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/big_boats.gd --day
## --state=open,side,full,flutter,yard,sheet,jib : any other stand of the sails under way (for T2)

var f
var m
var _boats := {}                       # name -> the node
var _sea := Vector2.ZERO               # open water
var _spots := {}
var _land := Vector2.ZERO              # level ground for the boats hauled out and the one on the stocks


func run(main) -> void:
	m = main
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "paused"
	QA.prep(m, float(QA.arg("hour", "13")))
	if QA.has("list"):
		_list()
	elif QA.has("day"):
		await _day()
	else:
		_harbour()
		for i in 8:
			await m.get_tree().process_frame
		if QA.has("time"):
			await _time()
		else:
			await _pictures(QA.arg("out", "/tmp/big_boats"))
	print("QA big boats: done")
	m.get_tree().quit()


## A well and a dock in the port's cove, as tests/qa/gozzo.gd has them; the harbour master gives the boats their berths.
func _harbour() -> void:
	f.new_game()
	f.place_service("fountain", Vector2(66, -66))
	for k in ["stone", "wood"]:
		Towns.book(0).stock[k] = 500
	Towns.book(0).purse = 5000
	var dock := Vector2(76, -86)
	for q in [Vector2(76, -86), Vector2(84, -84), Vector2(90, -70), Vector2(80, -96)]:
		if f.place_service("dock", f.place_spot("dock", q)) == "":
			dock = q
			break
	f.refresh()
	f.finish_steps()
	for s in f.services:
		s.erase("site")
	f.refresh()
	f._boats_sig = "qa"
	var best := INF                                            # open water: deep all round, as near to the town as may be
	for x in range(-240, 400, 12):
		for z in range(-420, 200, 12):
			var p := Vector2(x, z)
			var d := p.distance_to(dock)
			if d >= best or d < 60.0:
				continue
			var ok := true
			for k in 16:
				for r: float in [18.0, 40.0, 62.0]:
					var q := p + Vector2.from_angle(TAU * k / 16.0) * r
					ok = ok and PlotField.height(q.x, q.y) < -4.0
				if not ok:
					break
			if ok:
				best = d
				_sea = p
	best = INF                                                 # and the flattest ground near the dock
	for x in range(-60, 61, 6):
		for z in range(-60, 61, 6):
			var p := dock + Vector2(x, z)
			var hs := []
			for k in 16:
				for r: float in [5.0, 11.0, 17.0]:
					var q := p + Vector2.from_angle(TAU * k / 16.0) * r
					hs.append(PlotField.height(q.x, q.y))
			if hs.min() > 0.8 and hs.max() - hs.min() + p.distance_to(dock) * 0.01 < best and p.distance_to(Vector2(66, -66)) > 24.0:
				best = hs.max() - hs.min() + p.distance_to(dock) * 0.01
				_land = p
	var hm = f.moorings()
	hm.refresh()
	hm._solids = hm._solid_things()
	var list := []
	for e in [["qa:leudo", "leudo"], ["qa:tartana", "tartana"], ["fish:qa0:0", "gozzo"], ["fish:qa1:0", "gozzo"]]:
		list.append(Mooring._boat(e[0], e[1], 0, Vector2(66, -66), Vector2(66, -66), 160.0))
	list = hm.boats() + list
	for i in list.size():
		list[i]["i"] = i
	_spots = HarbourMaster.allot(list, hm.world(), {})
	print("QA big boats: open water at %s, %.0f m from the dock; berths: %s" % [str(_sea), best, ", ".join(["qa:leudo", "qa:tartana"].map(func(k): return "%s %s at %s" % [k, _spots.get(k, {}).get("how", "none"), str(_spots.get(k, {}).get("at", "-"))]))])


func _clear() -> void:
	for k in _boats:
		_boats[k].queue_free()
	_boats.clear()


func _put(name: String, id: String, at: Vector2, yaw: float, variant: String, cargo := {}, spot := {}) -> Node3D:
	var hull: Array = Trades.cfg.boats.hulls[1] if id == "gozzo" else []
	var b := PropKit.add(f, id, Vector3(at.x, 0.0, at.y), yaw, variant, {"HullPaint": Color(hull[0], hull[1], hull[2])} if not hull.is_empty() else {})
	b.name = "QA_" + name
	_boats[name] = b
	if not cargo.is_empty():
		f._show_cargo(b, id, cargo)
	if not spot.is_empty():
		f.moorings().tie(b, spot)
	f.float_boat.call(b)
	if variant == "Sailing" and BigBoats.is_new(b) and QA.arg("state") != "":
		var s := Array(QA.arg("state").split(",")).map(func(x): return float(x))
		BigBoats.set_sail(b, {"open": s[0], "side": s[1], "full": s[2], "flutter": s[3], "yard": s[4], "sheet": s[5], "jib": s[6]})
	return b


func _draw(new: bool) -> void:
	StoneRun.set_on("big_boats", new)
	_clear()
	await m.get_tree().process_frame
	_put("tartana-sea", "tartana", _sea + Vector2(-26, 0), 40.0, "Sailing")
	_put("leudo-sea", "leudo", _sea + Vector2(26, 0), 40.0, "Sailing")
	_put("family-gozzo", "gozzo", _sea + Vector2(-1, 47), 90.0, "Afloat")
	_put("family-tartana", "tartana", _sea + Vector2(0, 57), 90.0, "Afloat")
	_put("family", "leudo", _sea + Vector2(0, 70), 90.0, "Afloat")
	for id in ["tartana", "leudo"]:
		var sp: Dictionary = _spots.get("qa:" + id, {})
		if not sp.is_empty():
			_put(id + "-berth", id, sp.at, rad_to_deg(float(sp.yaw)), "Afloat", {}, sp)
	for e in [["beach", "leudo", 5.5, "Beached"], ["beach-tartana", "tartana", -3.0, "Beached"], ["beach-stocks", "boat_frame", -11.0, "Tartana"]]:
		var q := _land + Vector2(e[2], 0)
		var y := -INF
		for k in 9:
			y = maxf(y, PlotField.height(q.x, q.y + k * 1.4 - 5.6))
		_boats[e[0]] = PropKit.add(f, e[1], Vector3(q.x, y, q.y), 90.0 if e[0] == "beach-stocks" else 0.0, e[3])
		if BigBoats.is_new(_boats[e[0]]):
			BigBoats.lie(_boats[e[0]], PlotField.height)
	_put("tartana-load", "tartana", _sea + Vector2(-26, -45), 200.0, "Afloat", {"fish": 20})
	_put("leudo-load", "leudo", _sea + Vector2(26, -45), 200.0, "Afloat", {"wine": 18, "stone": 12, "grain": 10})


func _pictures(out: String) -> void:
	var ways := {"new": [true], "old": [false]}.get(QA.arg("ways"), [true, false]) as Array
	for new in ways:
		await _draw(new)
		for i in 4:
			await m.get_tree().process_frame
		for name in _boats:
			if name.begins_with("family-") or name.begins_with("beach-"):
				continue
			var b: Node3D = _boats[name]
			var long := 13.0 if name.begins_with("tartana") else 19.0
			var yaw := rad_to_deg(b.transform.basis.get_euler().y)
			var views := [["close", 62.0, -13.0, long * 1.75, 0.33], ["deck", 200.0, -38.0, long * 0.95, 0.08], ["40m", 120.0, -33.0, 40.0, 0.2], ["150m", 120.0, -40.0, 150.0, 0.1]]
			if name.ends_with("berth"):
				views = [["close", 140.0, -24.0, long * 1.6, 0.25], ["40m", 120.0, -33.0, 40.0, 0.2], ["150m", 120.0, -40.0, 150.0, 0.1]]
			if name.ends_with("load"):
				views = [["close", 215.0, -32.0, long * 0.9, 0.08]]
			if name == "family":
				views = [["close", 90.0, -26.0, 34.0, 0.12], ["40m", 118.0, -36.0, 44.0, 0.1], ["150m", 120.0, -40.0, 150.0, 0.1]]
			if name == "beach":
				views = [["close", 35.0, -24.0, 34.0, 0.14], ["40m", 150.0, -34.0, 44.0, 0.1]]
			for v in views:
				var n := "%s-%s" % [name, v[0]]
				if QA.arg("only") != "" and not n in QA.arg("only").split(",") and not name in QA.arg("only").split(","):
					continue
				var at := Vector3(b.position.x, b.position.y + long * float(v[4]), b.position.z) + (Vector3(-1, 0, -11) if name == "family" else (Vector3(-8, 0, 0) if name == "beach" else Vector3.ZERO))
				QA.look(m, at, yaw + float(v[1]), float(v[2]), float(v[3]), 45.0)
				var t0 := Time.get_ticks_msec()
				await QA.snap(m, "%s/%s%s.png" % [out, n, "" if new else "-old"], 4)
				print("QA view %s %s: %s (%.0f s)" % [n, "new" if new else "old", _count(), (Time.get_ticks_msec() - t0) / 1000.0])
	_clear()


func _count() -> String:
	return "%d draw calls, %d triangles" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]


## Triangles, parts and surfaces (= draws) of each boat, old and new.
func _list() -> void:
	for id in ["tartana", "leudo"]:
		for variant in ["Afloat", "Sailing", "Beached"]:
			for new in [false, true]:
				StoneRun.set_on("big_boats", new)
				var b := PropKit.add(f, id, Vector3.ZERO, 0.0, variant)
				var tris := 0
				var parts := 0
				var draws := 0
				var each := PackedStringArray()
				for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
					parts += 1
					var n := 0
					for i in mi.mesh.get_surface_count():
						draws += 1
						var c: int = (mi.mesh as ArrayMesh).surface_get_array_index_len(i)
						n += (c if c > 0 else (mi.mesh as ArrayMesh).surface_get_array_len(i)) / 3
					tris += n
					each.append("%s %d" % [mi.name, n])
				print("QA list: %s %s %s: %d triangles in %d meshes, %d draws (%s)" % ["new" if new else "old", id, variant, tris, parts, draws, ", ".join(each)])
				if new and variant == "Sailing":
					print("QA list: %s rig near, further, far: %s; %s" % [id, str(BigBoats._rig[id].mesh.get_meta("lighter")), str(BigBoats._rig[id].mesh.get_meta("count"))])
				f.remove_child(b)
				b.free()
	StoneRun.set_on("big_boats", true)


## Ten boats under sail near the eye, old and new taking turns: the whole frame, draw calls and triangles.
func _time() -> void:
	var t := {}
	for turn in int(QA.arg("turns", "4")):
		for new in [true, false]:
			StoneRun.set_on("big_boats", new)
			_clear()
			for k in 3:
				await m.get_tree().process_frame
			for k in 10:
				_put("t%d" % k, "tartana" if k % 2 == 0 else "leudo", _sea + Vector2((k % 5) * 26 - 52, (k / 5) * 34 - 17), 30.0 + k * 11, "Sailing")
			for v in [["near", 45.0], ["usual", 150.0]]:
				QA.look(m, Vector3(_sea.x, 2.0, _sea.y), 120.0, -36.0, v[1])
				for k in 4:
					await m.get_tree().process_frame
				var fr := []
				for k in int(QA.arg("frames", "9")):
					var t0 := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					await m.get_tree().process_frame
					fr.append((Time.get_ticks_usec() - t0) / 1000.0)
				fr.sort()
				var key := "%s %s" % [v[0], "new" if new else "old"]
				(t.get_or_add(key, []) as Array).append(fr[fr.size() / 2])
				if turn == 0:
					print("QA count %s: %s" % [key, _count()])
	for k in t:
		var a: Array = t[k]
		print("QA time %s: %s; mean %.1f ms" % [k, str(a.map(func(x): return snappedf(x, 0.1))), a.reduce(func(x, y): return x + y) / a.size()])
	_clear()


func _day() -> void:
	Growth.speed = "fast"
	var was := {}
	var seen := {}
	var from: int = Records.today
	var frames := 0
	while Records.today < from + 2 and frames < 6000:
		await m.get_tree().process_frame
		frames += 1
		for b: Node3D in m.get_tree().root.find_children("*", "Node3D", true, false) if frames % 5 == 1 else []:
			if not b.has_meta("big_boat"):
				continue
			var line := b.get_node_or_null("MooringLine")
			var hold := b.get_node_or_null("Cargo")
			var who := str(b.get_meta("place", b.get_meta("route", b.name)))
			var now := "%s, sail %s, %d things on deck%s" % [b.get_meta("big_boat"), b.get_meta("sail_state"), hold.get_child_count() if hold else 0, ", made fast" if line != null and line.visible else ""]
			seen[who] = true
			if str(was.get(b, "")) != now and b.is_visible_in_tree():
				was[b] = now
				print("QA day %.2f h, %s: %s" % [f.live_hour(), who, now])
	print("QA day: %d big boats seen in %d frames" % [seen.size(), frames])
