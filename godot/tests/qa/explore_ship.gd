extends RefCounted
## EXPLORE1: a boat sent round an unknown island on a saved town, with the real clock:
##   -- --play --plotdraw --askplots --seachart --qasave=<slot> --qa=res://tests/qa/explore_ship.gd [--parts=sent] [--isle=giannutri] [--out=<dir>]
##   sent  the easy way: a boat is sent to a side of the sea. Its island opens piece by piece, is charted before it has been all the way round, and the boat comes home from there; saved and loaded on the way.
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
