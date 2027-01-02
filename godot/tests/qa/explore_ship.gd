extends RefCounted
## EXPLORE1: a boat sent round an unknown island on a saved town, with the real clock:
##   -- --play --plotdraw --askplots --seachart --qasave=<slot> --qa=res://tests/qa/explore_ship.gd [--parts=sent] [--isle=giannutri] [--out=<dir>]
##   sent  the easy way: a boat is sent to a side of the sea. Its island opens piece by piece, is charted before it has been all the way round, and the boat comes home from there; saved and loaded on the way.
##   steered  he steers her himself, with real clicks: points on the water, on the small map and on the old sea chart; Backspace, Enter, Esc; a course straight through an island nobody has seen: she stops off it
##         and waits; new points round it while she lies there and while she is under way; the island opens and is charted; she comes home by herself. Nothing of the line tells of the land before.
## (works without a window; with one it takes pictures)

const QA := preload("res://tests/qa/qa.gd")
var m
var f
var out := ""
var bad := 0
var n := 0
var isle := ""
var i := 0


func ok(yes: bool, what: String) -> void:
	n += 1
	bad += int(not yes)
	print("ES: " if yes else "ES FAILED: ", what)


func frames(k: int) -> void:
	for j in k:
		await m.get_tree().process_frame


func shot(nm: String, at: Vector3, yaw: float, pitch: float, far: float) -> void:
	if DisplayServer.get_name() == "headless" or out == "":
		return
	var was: String = Growth.speed
	m.get_viewport().disable_3d = false
	f.set_speed("paused")
	QA.look(m, at, yaw, pitch, far)
	await frames(8)
	await QA.snap(m, "%s/%s.jpg" % [out, nm], 4)
	m.get_viewport().disable_3d = true                         # (nothing is painted while it sails)
	f.set_speed(was)


func run(main) -> void:
	m = main
	f = m.field
	out = QA.arg("out")
	isle = QA.arg("isle", "giannutri")
	i = Island.index_of(isle)
	Play.cfg["autosave"] = false
	m.get_viewport().disable_3d = DisplayServer.get_name() != "headless"
	await frames(30)
	for p in QA.arg("parts", "sent").split(","):
		await call("_" + p)
	print("ES: %d checks, %d failed (%s)" % [n, bad, QA.arg("parts", "sent")])
	m.get_tree().quit(0 if bad == 0 else 1)


func _fresh() -> int:
	Chart.trips = []
	Chart.reset(str(Island.isles[0].name))
	UnknownSea.reset()
	UnknownSea.open_charted()
	LieOff.cfg.on = false                                      # (that is another job's: here it comes straight in)
	RoughSea.cfg.on = false
	var tid := int(Towns.ids()[0])
	Towns.book(tid).purse = 500
	return tid


func _sent() -> void:
	var tid := _fresh()
	var b := Boatyard.cfg
	if Boatyard.on:
		Boatyard.add(f.boat_book(tid), "gozzo")
	await frames(10)
	var mid: Vector2 = Island.isles[i].at
	var why: String = f.explore(tid, isle, "gozzo")
	ok(why == "", "sent: %s %s" % [why, f.note])
	if why != "":
		return
	var t: Dictionary = Chart.trips[0]
	ok(t.has("round") and SeaLanes.crosses_land(t.path, 20.0) == null and SeaLanes.crosses_land(t.back, 20.0) == null, "its ways keep to the water: %d m out and round, %d m home; %d s in all" % [int(SeaLanes.length(t.path)), int(SeaLanes.length(t.back)), int(Chart.whole(t))])
	var key := "x%d" % int(t.id)
	f.set_speed("fastest")
	var share := 0.0
	var steps := 0
	var shots := [0.05, 0.4, 0.75]
	var last := Vector2.INF
	var jump := 0.0
	var worst := ""
	var then := 0.0
	var saved := false
	var named := false
	var t0 := Time.get_ticks_msec()
	while not Chart.known(isle) and Time.get_ticks_msec() - t0 < 200000:
		await frames(1)
		var s := Lookout.share(i)
		steps += int(s > share)
		share = s
		named = named or not Chart.known(isle) and not UnknownSea.called(isle).begins_with("the ")
		if f._voyage_boats.has(key):
			var nd: Node3D = f._voyage_boats[key]
			var p := Vector2(nd.position.x, nd.position.z)
			var g: float = float(t.gone) + f._since_step()
			if last != Vector2.INF and p.distance_to(last) > maxf(1.5, (g - then) * 4.5 + 1.0):
				jump = maxf(jump, p.distance_to(last))
				worst = "%.1f s: %s to %s in %.2f s" % [g, last, p, g - then]
			last = p
			then = g
		if not shots.is_empty() and share > shots[0]:
			var at: Vector2 = Chart.at(t).at
			var k := 3 - shots.size()
			shots.pop_front()
			await shot("sent_%d" % k, Vector3(mid.x, 10, mid.y), rad_to_deg(atan2((at - mid).x, (at - mid).y)), -32.0, 420.0)
			await shot("sent_%d_low" % k, Vector3(at.x, 4, at.y), rad_to_deg(atan2((at - mid).x, (at - mid).y)), -10.0, 90.0)
			await shot("sent_%d_chart" % k, Vector3(mid.x * 0.6, 0, mid.y * 0.6), 0.0, -80.0, 1500.0)
			last = Vector2.INF
			if k == 1 and not saved:
				saved = true
				f.set_speed("paused")
				var cover := UnknownSea.cover.duplicate()
				ok(SaveGame.save(f, "es_qa"), "saved on the way")
				var d = UnknownSea.to_save()
				UnknownSea.from_save(bytes_to_var(var_to_bytes(d)))
				ok(UnknownSea.cover == cover and UnknownSea.glimpsed.has(isle) and not Chart.known(isle), "what was seen is the same when it is read back")
				f.set_speed("fastest")
	ok(Chart.known(isle), "%s is charted, %d%% of its coast seen, after %d s" % [isle, int(share * 100), int(t.gone)])
	ok(steps >= 6 and not named, "it opened in %d steps, and nobody knew its name before" % steps)
	ok(jump == 0.0, "the boat never jumped on its way (%s)" % worst)
	await frames(4)
	ok(float(t.secs) <= float(t.gone) + 0.01, "it turns for home there and then")
	ok(SeaLanes.crosses_land(t.back, 20.0) == null and SeaLanes.length(t.back) > 50.0, "its way home from there is water, %d m" % int(SeaLanes.length(t.back)))
	jump = 0.0
	last = Vector2.INF
	var seen_home := Vector2.INF
	t0 = Time.get_ticks_msec()
	while Chart.trips.size() > 0 and Time.get_ticks_msec() - t0 < 100000:
		await frames(1)
		if f._voyage_boats.has(key) and is_instance_valid(f._voyage_boats[key]):
			var nd: Node3D = f._voyage_boats[key]
			var p := Vector2(nd.position.x, nd.position.z)
			var g: float = float(t.gone) + f._since_step()
			if last != Vector2.INF and p.distance_to(last) > maxf(1.5, (g - then) * 4.5 + 1.0):
				jump = maxf(jump, p.distance_to(last))
				worst = "%.1f s: %s to %s in %.2f s" % [g, last, p, g - then]
			last = p
			then = g
			seen_home = p
	ok(Chart.trips.is_empty(), "it is home")
	ok(jump == 0.0, "and never jumped on its way home (%s)" % worst)
	ok(seen_home.distance_to(t.back[0]) < 12.0, "it came back to where it lay (%.1f m off)" % seen_home.distance_to(t.back[0]))
	await shot("sent_home", Vector3(mid.x, 10, mid.y), 200.0, -32.0, 420.0)


# ---------------------------------------------------------------- steered by him

func click(at: Vector2, button := MOUSE_BUTTON_LEFT, shift := false) -> void:
	for what in ["move", "down", "up"]:
		var e: InputEventMouse = InputEventMouseMotion.new() if what == "move" else InputEventMouseButton.new()
		if what != "move":
			e.button_index = button
			e.pressed = what == "down"
			e.shift_pressed = shift
		e.position = m.get_viewport().get_final_transform() * at
		e.global_position = e.position
		Input.parse_input_event(e)
		await frames(2)


func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)


func _on_screen(p: Vector2) -> Vector2:
	return m.cam.unproject_position(Vector3(p.x, 0.0, p.y))


var _last := Vector2.INF
var _then := 0.0
var _trip_id := -1

## Her boat on the picture goes on evenly, and never over land.
func _watch(t: Dictionary, jumps: Array) -> void:
	var k := "x%d" % int(t.id)
	if not f._voyage_boats.has(k) or not is_instance_valid(f._voyage_boats[k]):
		return
	var nd: Node3D = f._voyage_boats[k]
	var p := Vector2(nd.position.x, nd.position.z)
	if _last != Vector2.INF and p.distance_to(_last) > maxf(1.5, (Coin.clock - _then) * 4.5 + 1.5):
		jumps.append("%s to %s in %.2f s" % [_last, p, Coin.clock - _then])
	if PlotField.height(p.x, p.y) > -0.3 and p.distance_to(t.back[0]) > 40.0:
		jumps.append("over land at %s" % p)
	_last = p
	_then = Coin.clock


func _until(t: Dictionary, jumps: Array, what: Callable, most := 60.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not what.call():
		if Time.get_ticks_msec() - t0 > most * 1000.0:
			return false
		await frames(1)
		_watch(t, jumps)
	return true


func _steered() -> void:
	var tid := _fresh()
	if Boatyard.on:
		Boatyard.add(f.boat_book(tid), "gozzo")
	await frames(10)
	f.set_speed("paused")
	var H: Helm = f.helm
	var S: Dictionary = Island.isles[i]
	var mid: Vector2 = S.at
	# from the dock card, with its button
	f.dock_tab = "boats"
	f._fill_service_popup(f._dock_of(tid))
	await frames(6)
	var free := DockFacts.boats(f, tid).filter(func(r): return r.job == "free")
	ok(not free.is_empty(), "a boat is free")
	var b: Button = null
	for q in m.get_tree().root.find_children("BoatSteer", "Button", true, false):
		if q.is_visible_in_tree():
			b = q
	print("ES: button on the card: %s" % (b != null))
	if b != null:
		b.pressed.emit()
	else:
		H.take(tid, "gozzo")
	await frames(4)
	ok(H.is_open() and f.tool_hint() == Helm.say("ask"), "she is in hand: %s" % f.tool_hint())
	var purse := int(Towns.book(tid).purse)
	# points in the usual view
	var home := H.start()
	var out_ := (mid - home).normalized()
	QA.look(m, Vector3(home.x, 0, home.y) + Vector3(out_.x, 0, out_.y) * 60.0, 0.0, -60.0, 330.0)
	await frames(6)
	var p1 := home + out_ * 70.0
	await click(_on_screen(p1), MOUSE_BUTTON_LEFT, true)
	ok(H.points.size() == 1 and H.points[0].distance_to(p1) < 3.0, "Shift and a click: a point on the water (%s)" % H.points)
	await click(_on_screen(p1 + out_.orthogonal() * 30.0))
	ok(H.points.size() == 2, "a plain click too")
	await key(KEY_BACKSPACE)
	ok(H.points.size() == 1, "Backspace takes the last one back")
	await shot("steer_points", Vector3(home.x, 0, home.y) + Vector3(out_.x, 0, out_.y) * 60.0, 20.0, -35.0, 260.0)
	f.set_speed("paused")
	# on land he knows: no point
	var n0 := H.points.size()
	ok(H.add(Vector2.ZERO) == Helm.say("land") and H.points.size() == n0, "no point on land he knows")
	# on the old sea chart: a point on the far side of an island nobody has seen
	var far: Vector2 = mid + out_ * (UnknownSea.reach(i, out_) + 90.0)
	QA.look(m, Vector3(mid.x * 0.7, 0, mid.y * 0.7), 0.0, -80.0, 1500.0)
	await _frames_until(func(): return H._chart_on(), 200)
	if H._chart_on():
		await click(_on_screen(far))
		ok(H.points.size() == 2 and H.points[1].distance_to(far) < 12.0, "a click on the old sea chart: %s, asked %s" % [H.points, far])
	else:
		print("ES: no chart here")
		H.add(far)
	var long := SeaLanes.length(H.line())
	var flat := home.distance_to(H.points[0]) + H.points[0].distance_to(H.points[1])
	ok(absf(long - flat) < flat * 0.02, "the line goes straight through land that nobody has seen: %.0f m, %.0f m as the gull flies" % [long, flat])
	ok(H.add(mid) == "" and H.points.size() == 3, "a point on hidden land is taken like any other")
	H.back()
	await shot("steer_chart", Vector3(mid.x * 0.7, 0, mid.y * 0.7), 0.0, -80.0, 1500.0)
	f.set_speed("paused")
	# on the small map
	var panel = m.sea_map_panel
	if panel != null and panel.has_meta(&"to_map"):
		var to: Array = panel.get_meta(&"to_map")
		var q: Vector2 = mid + Vector2(0, 160)
		await _small_click((q - to[0]) * float(to[1]) + to[2])
		ok(H.points.size() == 3 and H.points[2].distance_to(q) < 12.0, "a click on the small map: %s, asked %s" % [H.points[-1], q])
		await _small_click((q - to[0]) * float(to[1]) + to[2], MOUSE_BUTTON_RIGHT)
		ok(H.points.size() == 2, "a right-click takes it back")
	# off she goes, straight at it
	await key(KEY_ENTER)
	ok(not H.is_open() and Chart.trips.size() == 1 and int(Towns.book(tid).purse) == purse - int(Chart.cfg.provisions), "Enter sends her: %s" % f.note)
	if Chart.trips.is_empty():
		return
	var t: Dictionary = Chart.trips[0]
	ok(SeaLanes.length(UnknownSea.told_way(t, Chart.course(t))) > SeaLanes.length(t.path) + 50.0 and Chart.told_whole(t) > Chart.whole(t) - 200.0, "what is told goes by his course, not by the land on it")
	print("ES: his course %d m, hers %d m; told home after %d s, really %d" % [int(SeaLanes.length(t.plan)), int(SeaLanes.length(t.path)), int(Chart.told_whole(t)), int(Chart.whole(t))])
	var jumps := []
	_last = Vector2.INF
	f.set_speed("fastest")
	ok(await _until(t, jumps, func(): return UnknownSea.shows(isle)), "she sights land")
	await frames(20)
	ok(preload("res://scripts/news.gd").has("land:" + isle), "Land ahoy!")
	ok(await _until(t, jumps, func(): return float(t.gone) >= float(t.secs)), "and stops off it")
	await frames(10)
	var lies: Vector2 = Chart.at(t).at
	ok(Lookout.near(i, lies) and Island.coast(lies.x, lies.y) < -10.0 and not Chart.known(isle), "%.0f m off its coast, and it is not charted" % -Island.coast(lies.x, lies.y))
	ok(str(f.note).contains("lies off it") or t.stops == false, "and says so: %s" % f.note)
	f.set_speed("paused")
	# he takes her in hand with a click on her
	QA.look(m, Vector3(lies.x, 0, lies.y), 30.0, -40.0, 200.0)
	await frames(8)
	await shot("steer_land", Vector3(lies.x, 0, lies.y), rad_to_deg(atan2((lies - mid).x, (lies - mid).y)), -22.0, 230.0)
	f.set_speed("paused")
	QA.look(m, Vector3(lies.x, 0, lies.y), 30.0, -40.0, 200.0)
	await frames(8)
	var nd: Node3D = f._voyage_boats["x%d" % int(t.id)]
	await click(m.cam.unproject_position(nd.global_position + Vector3(0, 2, 0)))
	ok(H.is_open() and is_same(H.trip, t), "a click on her: in hand again")
	if not H.is_open():
		H.take_trip(t)
	var ring := Lookout.round_from(i, lies, f.sea_path)
	for k in range(0, 5):
		H.add(ring[k])
	ok(H.points.size() >= 4, "%d points round it" % H.points.size())
	ok(H.send() == "", "new points for a boat that lies there: %s" % f.note)
	f.set_speed("fastest")
	ok(await _until(t, jumps, func(): return float(t.gone) > float(t.secs) * 0.5 or float(t.gone) >= float(t.secs)), "she is under way")
	# and while she sails
	H.take_trip(t)
	for k in range(4, ring.size()):
		H.add(ring[k])
	ok(H.send() == "", "new points while she sails: %s" % f.note)
	var steps := 0
	while not Chart.known(isle) and Chart.trips.size() == 1 and steps < 8:
		if not await _until(t, jumps, func(): return Chart.known(isle) or float(t.gone) >= float(t.secs) + 1.0, 60.0):
			break
		steps += 1
		if not Chart.known(isle):                                 # (land where he had not seen any: on round it from there)
			H.take_trip(t)
			ring = Lookout.round_from(i, Chart.at(t).at, f.sea_path)
			for k in range(1, 5):
				H.add(ring[k])
			H.send()
	ok(Chart.known(isle), "%s is charted by a boat steered round it (stopped %d times more)" % [isle, maxi(steps - 1, 0)])
	await shot("steer_done", Vector3(mid.x, 10, mid.y), 200.0, -32.0, 420.0)
	_last = Vector2.INF
	f.set_speed("fastest")
	if Chart.trips.size() == 1:
		H.take_trip(t)
		H.home()
		ok(not H.is_open() and float(t.gone) >= float(t.secs) - 0.5, "home now: %s" % f.note)
	ok(await _until(t, jumps, func(): return Chart.trips.is_empty(), 90.0), "she is home")
	ok(jumps.is_empty(), "she never jumped nor sailed over land %s" % str(jumps.slice(0, 4)))


## On the small map; without a window it lies beyond the edge of what there is: then it is told of the click directly.
func _small_click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var s: Control = f.helm._small
	if DisplayServer.get_name() != "headless":
		await click(s.get_global_rect().position + at, button)
		return
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = true
	e.position = at
	s._gui_input(e)


func _frames_until(what: Callable, most: int) -> void:
	for k in most:
		if what.call():
			return
		await frames(1)


## The small map alone (a window).
func _small() -> void:
	var tid := _fresh()
	if Boatyard.on:
		Boatyard.add(f.boat_book(tid), "gozzo")
	await frames(10)
	f.set_speed("paused")
	var H: Helm = f.helm
	H.take(tid, "gozzo")
	await frames(6)
	var to: Array = m.sea_map_panel.get_meta(&"to_map")
	var q := Vector2(520, 330)
	var at: Vector2 = (q - to[0]) * float(to[1]) + to[2]
	var s: Control = H._small
	var e := InputEventMouseMotion.new()
	e.position = m.get_viewport().get_final_transform() * (s.get_global_rect().position + at)
	e.global_position = e.position
	Input.parse_input_event(e)
	await frames(3)
	print("ES: map %s, sheet %s, at %s, mouse %s over %s" % [m.sea_map_panel.get_global_rect(), s.get_global_rect(), at, m.get_viewport().get_mouse_position(), m.get_viewport().gui_get_hovered_control()])
	await _small_click(at)
	ok(H.points.size() == 1 and H.points[0].distance_to(q) < 12.0, "a click on the small map: %s %s" % [H.points, f.note])
