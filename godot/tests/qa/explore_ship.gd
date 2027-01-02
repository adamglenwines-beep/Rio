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


# ---------------------------------------------------------------- the small finds

func _finds() -> void:
	var tid := _fresh()
	Finds.reset()
	m.sun_follows = false
	m._set_time(11.0)
	f.finds_view.still = RenderingServer.get_current_rendering_method() != "forward_plus"
	var S := Finds.spots()
	ok(S.size() == Finds.cfg.finds.size(), "%d finds" % S.size())
	await secs_(0.8)
	ok(f.finds_view.nodes.is_empty(), "none is there before its water is seen")
	var only := QA.arg("only")
	for id in S:
		if only != "" and not id in only.split(","):
			continue
		var at: Vector2 = S[id].at
		var sea: Vector2 = S[id]["in"]
		UnknownSea.look_from(at + sea * 30.0)
		f.finds_view._wait = 0.0
		await secs_(0.7)
		var n = f.finds_view.nodes.get(id)
		ok(n != null and n.visible, "%s is there" % id)
		if n == null:
			continue
		var Spot := preload("res://scripts/book_spot.gd")          # the town's book finds a place to draw it from
		if id == "whale":
			f.finds_view.hold = "whale"
			f.finds_view._ride("whale", n)
		var look = Spot.new(f, Spot.boat(n), null)
		var turns := 0
		while not look.step(20.0) and turns < 2000:
			turns += 1
		ok(not look.found.is_empty(), "%s: %d places to draw it from" % [id, look.found.size()])
		f.finds_view.hold = ""
		var y := PlotField.height(at.x, at.y)
		if id == "whale":
			f.finds_view.hold = "whale"
			f.finds_view._wait = 1e6
		f.set_speed("paused")
		for v in [["near", 15.0 if id in ["chest", "jars", "shrine"] else 30.0, -14.0], ["far", 75.0, -22.0]]:
			await shot("find_%s_%s" % [id, v[0]], Vector3(at.x, maxf(y, 0.0) + 1.0, at.y), rad_to_deg(atan2(sea.x, sea.y)) + 18.0, v[2], v[1])


func secs_(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await frames(1)


## A boat that passes them: each is told, its gift is brought home, the town's book tells of it.
func _found() -> void:
	var tid := _fresh()
	Finds.reset()
	if Boatyard.on:
		Boatyard.add(f.boat_book(tid), "gozzo")
	await frames(10)
	var S := Finds.spots()
	var H: Helm = f.helm
	H.take(tid, "gozzo")
	if QA.arg("find") != "":                                  # (one that is on a shore, found there and then: for its drawing in the book)
		UnknownSea.look_from(S[QA.arg("find")].at + S[QA.arg("find")]["in"] * 30.0)
		Finds.found(QA.arg("find"), tid)
	var go_to := ["casks", "timber"] if QA.arg("all") == "" else ["casks", "timber", "whale"]
	go_to.sort_custom(func(a, b): return (S[a].at as Vector2).length() < (S[b].at as Vector2).length())
	if QA.arg("all") == "":
		go_to = go_to.slice(0, 1)
	for id in go_to:
		ok(H.add(S[id].at + Vector2(20, 0)) == "", "a point near the %s" % id)
	ok(H.send() == "", "sent: %s" % f.note)
	var t: Dictionary = Chart.trips[0]
	var jumps := []
	_last = Vector2.INF
	var wood: int = Stock.lying(Towns.book(tid), "wood")
	var purse := int(Towns.book(tid).purse)
	f.set_speed("fastest")
	ok(await _until(t, jumps, func(): return Finds.got.size() >= 1, 60.0), "one is found: %s" % [Finds.got])
	ok(preload("res://scripts/news.gd").list.any(func(e): return str(e.kind) == "find"), "its button: %s" % [preload("res://scripts/news.gd").list])
	ok(await _until(t, jumps, func(): return Finds.got.size() >= go_to.size() or Chart.trips.is_empty(), 90.0) and Finds.got.size() >= go_to.size(), "all on her way: %s, she carries %s" % [Finds.got, t.get("gifts", {})])
	if Chart.trips.size() == 1:
		H.take_trip(t)
		H.home()
	ok(await _until(t, jumps, func(): return Chart.trips.is_empty(), 90.0), "home")
	await frames(3)
	print("ES: purse %d before, %d now; wood %s before, now %s; %s" % [purse, int(Towns.book(tid).purse), wood, Stock.lying(Towns.book(tid), "wood"), f.note])
	ok(QA.arg("find") != "" or not t.has("gifts") and str(f.note).contains("brought home"), "what she found is ashore")
	var day := Records.today
	ok(await _until(t, [], func(): return Records.today > day, 100.0), "a sunrise on")
	await secs_(2.0)
	var L: Array = TownBook.entries(tid).filter(func(e): return str(e.kind) == "find")
	ok(L.size() >= 1, "the town's book: %s" % [L.map(func(e): return [e.text, e.get("art", "no drawing yet")])])
	if DisplayServer.get_name() != "headless":
		TownBook.cfg.drawing["any_time"] = true
		await _frames_until(func(): return L.any(func(e): return e.has("art")), 3000)
		print("ES: drawings: %s" % [L.map(func(e): return [e.what, e.get("art", "-")])])
	else:
		SaveGame.save(f, "es_book")
	ok(jumps.is_empty(), "no jumps %s" % [jumps.slice(0, 3)])


# ---------------------------------------------------------------- saved on the way, and opened in another game

func _keep() -> void:
	var tid := _fresh()
	if Boatyard.on:
		Boatyard.add(f.boat_book(tid), "gozzo")
	await frames(10)
	var H: Helm = f.helm
	H.take(tid, "gozzo")
	var mid: Vector2 = Island.isles[i].at
	H.add(mid)
	ok(H.send() == "", "sent: %s" % f.note)
	var t: Dictionary = Chart.trips[0]
	f.set_speed("fastest")
	ok(await _until(t, [], func(): return float(t.gone) > 90.0), "under way")
	f.set_speed("paused")
	Finds.found("jars", tid, t)
	Finds.found("chest", tid, t)
	ok(SaveGame.save(f, "es_keep"), "saved with a boat on a course of his own, and %s found" % [Finds.got.keys()])
	var was := UnknownSea.cover.duplicate()
	UnknownSea.from_save(UnknownSea.to_save())
	ok(was == UnknownSea.cover, "what she has seen is the same after saving and loading")


## ... --qasave=es_keep --parts=resume, in the same home folder.
func _resume() -> void:
	LieOff.cfg.on = false
	RoughSea.cfg.on = false
	ok(Chart.trips.size() == 1 and Chart.trips[0].has("own") and Chart.trips[0].has("plan"), "the boat is on her way")
	ok(Finds.got.has("jars") and Finds.got.has("chest"), "what was found is still found")
	var t: Dictionary = Chart.trips[0]
	var tid := int(t.from)
	var purse := int(Towns.book(tid).purse)
	await frames(20)
	f.set_speed("fastest")
	_last = Vector2.INF
	var jumps := []
	ok(await _until(t, jumps, func(): return float(t.gone) >= float(t.secs), 60.0), "she comes to land and stops")
	f.helm.take_trip(t)
	ok(f.helm.is_open(), "she can be steered")
	f.helm.home()
	ok(await _until(t, jumps, func(): return Chart.trips.is_empty(), 90.0), "and is home")
	ok(jumps.is_empty(), "no jumps %s" % [jumps.slice(0, 3)])
	ok(int(Towns.book(tid).purse) >= purse + 40, "with the coin of the chest: %d, then %d" % [purse, int(Towns.book(tid).purse)])


## The book's drawing of a find: after "found" without a window, in the same home folder, in a window with the PC's renderer: --qasave=es_book --parts=drawn.
func _drawn() -> void:
	var tid: int = Towns.ids()[0]
	TownBook.cfg.drawing["any_time"] = true
	TownBook.cfg.drawing.kinds = {"find": "find"}
	var L: Array = TownBook.entries(tid).filter(func(e): return str(e.kind) == "find")
	ok(not L.is_empty(), "in the book: %s" % [L.map(func(e): return e.text)])
	f.set_speed("normal")
	await _frames_until(func(): return L.any(func(e): return e.has("art")), 900)
	ok(L.any(func(e): return e.has("art")), "drawn: %s" % [L.map(func(e): return [e.what, e.get("art", "-")])])
	print("ES: in %s" % OS.get_user_data_dir())
