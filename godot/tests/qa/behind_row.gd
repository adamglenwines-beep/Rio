extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
const Stories := preload("res://tests/qa/stories.gd")
## N9 (27 Dec 2026): a row of houses round the hill side of a piazza, families in them; then a road up the hill behind the row. With the real mouse and keys, in a new
## town. No house may change: not its floor, its door or its storeys. (Before, a house without a lane of its own took its floor from the nearest lane, and jumped up.)
## Then the piazza is raised twice and lowered three times with its own buttons, saved raised, and loaded: every door stays at the paving.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1600x900 --
##     --play --plotdraw --askplots --qa=res://tests/qa/behind_row.gd [--out=DIR: pictures before the road, after it, and with the piazza raised and lowered]
const ROAD := [Vector2(93, -44), Vector2(86, -48), Vector2(78, -50.5), Vector2(70, -50.8), Vector2(62, -51.5), Vector2(56, -54)]
const NEAR := 0.1                      # metres a door may be from the paving before it

static var kept := {}                  # what was found before the load (the script is started again after it)


func run(m) -> void:
	var f = m.field
	if not kept.is_empty():
		await _loaded(m)
		return
	var st = Stories.new()
	st.m = m
	st.f = f
	st.say = QA.has("storysay")
	st.shots = QA.arg("out", "")
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	Play.ready()
	Play.cfg.arrivals.first_families = 200
	await st._town([Stories.SHORE.slice(2)])                   # (the shore lane begins well away from the piazza)
	await st._draw(_ring(f), 60.0)
	if st.say:
		for h in st._planned():
			print("Behind the row: planned %s lane %d at %.1f, %.1f back %.2f, %.2f" % [h.pid, int(h.get("path", -1)), h.m.x, h.m.y, h.back.x, h.back.y])
	await st._round("Zone_hammer_all")
	await st._until_homes(4)
	await st._days(7)
	await st._frames(3)
	var was := _floors(f)
	for id in was:
		print("Behind the row: %s lane %d at %.1f, %.1f: floor %.2f, %d storeys, ground at its door %.2f" % [id, was[id][3], was[id][4].x, was[id][4].y, was[id][0], was[id][2], was[id][5]])
	print("Behind the row: %d homes lived in" % st._homes().size())
	await _snap(st, "1_before")
	var n0: int = f.plots.paths.size()
	await st._road(ROAD, Vector2(74, -40), 80.0)
	await st._days(1)
	await st._frames(3)
	var now := _floors(f)
	var moved := 0
	for id in was:
		if now.has(id) and absf(now[id][0] - was[id][0]) > 0.001 or not now.has(id) or now[id][1] != was[id][1]:
			moved += 1
			print("Behind the row: %s went from %.2f to %s" % [id, was[id][0], str(now.get(id, ["nothing"])[0])])
	await _snap(st, "2_after")
	var w: Dictionary = f.services[Towns.well_of(0, f.services)]
	var from := float(w.pad_y)
	var off := _off(f, w, "before")
	for k in 400:                                               # (the builders finish, so that the pictures show doors and windows)
		f._build_sites(1.0)
		if k % 40 == 0:
			await st._frames(1)
	await _snap(st, "2_built", true)
	for k in 7:                                                 # (twice up, three times down, and twice up again for the saved game)
		Towns.book(0).stock["stone"] = 99
		f._fill_service_popup(w)
		await st._frames(2)
		f.picker_box.find_child("PiazzaDown" if k in [2, 3, 4] else "PiazzaUp", true, false).pressed.emit()
		await st._frames(3)
		f.finish_steps()
		off += _off(f, w, "press %d" % (k + 1))
		if k == 1:
			await _snap(st, "3_raised", true)
		if k == 4:
			await _snap(st, "4_lowered", true)
			if float(w.pad_y) >= from:
				st.fails.append("the piazza did not go below where it began")
	if off > 0:
		st.fails.append("%d times a door was not at the paving" % off)
	print("Behind the row: %d houses, %d of them without a lane; %d road behind; %d changed: %s%s" % [was.size(), was.values().filter(func(q): return q[3] < 0).size(), f.plots.paths.size() - n0, moved,
		"PASS" if was.size() >= 4 and moved == 0 and st.fails.is_empty() and f.plots.paths.size() == n0 + 1 else "FAIL", " (" + "; ".join(st.fails) + ")" if not st.fails.is_empty() else ""])
	kept = {"floors": _floors(f), "y": float(w.pad_y), "bad": st.fails.size()}
	f.save_game("behind_row")
	f.load_game("behind_row")


## After the load: the floors as they were saved, and the doors at the paving.
func _loaded(m) -> void:
	var f = m.field
	for k in 5:
		await m.get_tree().process_frame
	f.finish_steps()
	var w: Dictionary = f.services[Towns.well_of(0, f.services)]
	var bad := _off(f, w, "loaded")
	var now := _floors(f)
	for id in kept.floors:
		if not now.has(id) or absf(now[id][0] - kept.floors[id][0]) > 0.001 or now[id][1] != kept.floors[id][1]:
			bad += 1
			print("Behind the row: %s was saved at %.2f and is at %s" % [id, kept.floors[id][0], str(now.get(id, ["nothing"])[0])])
	print("Behind the row, saved and loaded: %s" % ("PASS" if bad == 0 and now.size() == kept.floors.size() and is_equal_approx(float(w.pad_y), kept.y) else "FAIL"))
	m.get_tree().quit()


## How many houses at the piazza have a door that is not at its paving.
func _off(f, w: Dictionary, when: String) -> int:
	var out := 0
	var words := []
	for h in f.plots.houses:
		var p: Vector2 = h.m - h.back * 0.5
		if h.kind == "annex" or not Play.fixed.has(str(h.get("pid", ""))) or not Towns.on_piazza(w.at, p, 1.0):
			continue
		var d := float(h.floor_y) - float(w.pad_y)
		words.append("%.2f" % d)
		if absf(d) > NEAR:
			out += 1
	print("Behind the row: %s, paving at %.2f: doors over it %s%s" % [when, float(w.pad_y), ", ".join(words), "" if out == 0 else ": WRONG"])
	return out + (1 if words.size() < 4 else 0)


## A shape round the hill side of the well's piazza: along its edge, and thirteen metres further up.
func _ring(f) -> Array:
	var edge: Array = f.plots.fronts[0].poly
	var near := []
	var far := []
	for k in 6:
		var way := Vector2.from_angle(deg_to_rad(25.0 + 26.0 * k))
		var r := 0.0
		for i in edge.size():
			var hit = Geometry2D.segment_intersects_segment(Stories.WELL, Stories.WELL + way * 40.0, edge[i], edge[(i + 1) % edge.size()])
			r = maxf(r, Stories.WELL.distance_to(hit) if hit != null else 0.0)
		near.append(Stories.WELL + way * (r + 0.6))
		far.push_front(Stories.WELL + way * (r + 13.0))
	print("Behind the row: the shape %s" % str(near + far))
	return near + far


func _floors(f) -> Dictionary:
	var out := {}
	for h in f.plots.houses:
		if h.kind != "annex" and Play.fixed.has(str(h.get("pid", ""))):
			out[str(h.pid)] = [float(h.floor_y), str(h.door_at), int(h.floors), int(h.get("path", -1)), h.m, PlotField.height(h.m.x - h.back.x * 0.5, h.m.y - h.back.y * 0.5)]
	return out


func _snap(st, name: String, close := false) -> void:
	if st.shots == "":
		return
	DirAccess.make_dir_recursive_absolute(st.shots)
	st.f.set_tool("select")
	var screen: Array = st._screen()
	QA.prep(st.m, 11.0)
	if close:
		QA.look(st.m, Vector3(65, 4.0, -59), 200.0, -18.0, 22.0)
	else:
		QA.look(st.m, Vector3(69, 4.5, -57), 200.0, -24.0, 42.0)
	await st._snap(name, screen)
