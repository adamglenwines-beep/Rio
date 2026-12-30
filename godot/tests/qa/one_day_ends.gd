extends RefCounted
## DAY1: what the game may do under somebody the camera goes with: always drawn in full steps, also when the camera has looked elsewhere; a second town founded; their house taken down;
## another game loaded; a new game; the game closed.
## -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/one_day_ends.gd     [--close [--nobody]]
## --close: only the last: the game is closed with somebody followed, as with the cross of the window (the exit code and the last lines tell).
const Day := preload("res://tests/qa/one_day.gd")
const QA := preload("res://tests/qa/qa.gd")
const Closing := preload("res://tests/qa/closing.gd")
const SLOT := "one_day_ends"
static var loading := {}               # (the scene is made anew by a load: this script starts again with it)
var m
var f
var V: OneDayView
var day
var good := 0
var bad := 0


func _is(ok: bool, what: String) -> void:
	if ok: good += 1
	else:
		bad += 1
		print("DAY1E FAIL ", what)


func _frames(n: int) -> void:
	for i in n: await m.get_tree().process_frame


func _follow(sort: String, nth := 0) -> bool:
	for i in 9000:
		Growth.speed = "fast"                                    # (it may be night)
		var P: Dictionary = day._find(sort, nth)
		if not P.is_empty():
			m.cam.set_view({"target": Vector3(80, 4, -50), "yaw": 35.0, "pitch": -40.0, "dist": 60.0, "fov": 45.0})
			Growth.speed = "normal"
			await _frames(2)
			V.follow(P)
			await _frames(3)
			if V.on() and not V.state.over and (V.state.leg == {} or float(V.state.leg.arrive) > f.live_hour() + 0.15): return true
		await _frames(1)
	print("DAY1E nobody found: ", sort)
	return false


func _let_go_everywhere(after: String) -> void:
	_is(not V.on(), "%s: nobody is followed any more" % after)
	_is(m.cam.led == null, "%s: the camera is the player's" % after)
	_is(V._box == null or not V._box.visible, "%s: the line is gone" % after)
	_is(V._led == null and V._led_ride.is_empty(), "%s: nobody is left marked" % after)


func _settled() -> void:
	await _frames(20)
	while not f._steps.is_empty(): await m.get_tree().process_frame
	await _frames(20)


func run(game) -> void:
	m = game
	f = m.field
	V = f.one_day
	if QA.has("close"):
		await _close()
		return
	day = Day.new()
	day.f = f
	day.V = V
	Play.ready(); Play.cfg["autosave"] = false
	MoversView.on = true
	m.get_viewport().disable_3d = true
	Growth.speed = "normal"
	await _settled()
	f.set_tool("select")
	if loading.is_empty():
		await _steps()
		await _town()
		await _house()
		f.save_game(SLOT)
		_is(await _follow("p1"), "somebody to follow before the load")
		loading = {"good": good, "bad": bad, "id": str(V.who.get("id", ""))}
		f.load_game(SLOT)
		return
	good = loading.good
	bad = loading.bad
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
	_let_go_everywhere("a load")
	_is(OneDay.log_.values().all(func(d): return (d.of as Dictionary).is_empty() or int(d.day) >= 0), "a load: the day so far starts anew")
	_is(await _follow("p1"), "after the load somebody can be followed")
	await _frames(60)
	_is(V.on() and V.said != "", "and has a line")
	print("DAY1E after the load: ", V.said)
	f.new_game()
	await _settled()
	_let_go_everywhere("New game")
	_is(OneDay.log_.is_empty(), "New game: nothing is left of the old day")
	_is(V._way.is_empty() and V._ride.is_empty(), "New game: no way is left")
	print("DAY1E ends: %d right, %d wrong: %s" % [good, bad, "PASS" if bad == 0 else "FAIL"])
	m.get_tree().quit(0 if bad == 0 else 1)


## In every picture asked and moved on, whether the camera looks there, far away or elsewhere.
func _steps() -> void:
	for sort in ["p1", "water", "boat"]:
		if not await _follow(sort):
			if sort in ["p1", "water"]: _is(false, "nobody to follow: " + sort)
			continue
		await _frames(30)
		var w: Walker = V._led
		var R: Dictionary = V._led_ride
		_is(w != null or not R.is_empty(), "%s: the walk that is drawn is found (%s)" % [sort, str(V.state).left(400) + str(V.f.live_view._rides.get(V.who.get("tid", 0), {}).keys()).left(200)])
		if sort == "boat":                                        # (a house's name has colons of its own: cut at the first one, no crew was ever found)
			var c: Dictionary = f.fishing_day().crew(OneDay.boat_house(OneDay.owner(f, V.who.id)))
			var look: Color = R.g.g.look if R.has("g") else Color.BLACK
			_is(R.has("g") and (R.g.own as Dictionary).has("crew") and Vector3(look.r, look.g, look.b).is_equal_approx(c.man), "boat: ashore in the clothes they wear aboard")
		if w != null:
			var rested := 0
			for i in 240:
				if i == 60:                                          # another picture's camera, for a second: then it is back
					_away(true)
				if i == 120:
					_away(false)
				await _frames(1)
				if V._led != w: break
				if f.movers._pic - w.had > 0 or w.hidden or w.every != 1: rested += 1
			_is(rested == 0, "%s: %d pictures without a step" % [sort, rested])
		V.let_go()
		_is(w == null or not w.led, "%s: let go: may rest again like anybody" % sort)
		_is(not R.has("led"), "%s: let go: not marked" % sort)


var _other: Camera3D = null
func _away(yes: bool) -> void:
	if yes:
		_other = Camera3D.new()
		m.add_child(_other)
		_other.global_position = Vector3(3000, 50, 3000)
		_other.look_at(Vector3(6000, 50, 6000))
		_other.make_current()
	else:
		m.cam.make_current()
		_other.queue_free()


func _town() -> void:
	_is(await _follow("p1"), "somebody to follow while a town is founded")
	var who := str(V.who.get("id", ""))
	var before := Towns.ids().size()
	var n: int = f.services.size()
	Coin.purse += 5000
	var why := ""
	Chart.see("gorgona")
	f.sea_from = 0                                            # (as when its boats have landed)
	for q in Island.springs():
		why = f.place_service("fountain", q.at if q is Dictionary else q)
		if f.services.size() > n and f.services[-1].has("site"): break
		n = f.services.size()
	f.sea_from = -1
	var site: Dictionary = f.services[-1]
	_is(site.has("site"), "a site for a second town (%s)" % why)
	if site.has("site"):
		for i in 40:
			if not Founding.done(site.site): Founding.deliver(site.site, 999, 999, 9999, true)
		f._town_founded(site, 0)
	await _settled()
	_is(Towns.ids().size() > before, "a second town is founded (%d, %d)" % [before, Towns.ids().size()])
	_is(V.on() and str(V.who.get("id", "")) == who, "and the same person is followed still")
	_is(V.said != "", "with a line: " + V.said)
	V.let_go()


func _house() -> void:
	for sort in ["p1", "water"]:
		if not await _follow(sort): continue
		var hid := ""
		for h in f.plots.houses:
			var there: bool = f.house_id(h) == str(OneDay.owner(f, V.who.id).hid) if V.who.by == "name" else is_same(OneDay._house_at(f, V.who.home), h)
			if there and h.kind != "annex":
				hid = f.house_id(h)
				Play.homes.erase(str(h.pid))
				Play.unapprove(h.duplicate())
				break
		_is(hid != "", "%s: their house is found" % sort)
		print("DAY1E %s of %s: the house goes; the line: %s" % [sort, hid, V.said])
		f.refresh()
		f.refresh(false)
		await _settled()
		_is(not f.plots.houses.any(func(h): return f.house_id(h) == hid and Play.homes.get(str(h.get("pid", "")), 0) > 0), "%s: the house is gone" % sort)
		Growth.speed = "fast"
		for i in 900:
			await _frames(1)
			if not V.on(): break
		print("DAY1E then: %s" % (V.said if V.on() else "let go"))
		_is(not V.on() or V.said != "", "%s: a line or let go" % sort)
		Growth.speed = "normal"
		V.let_go()


func _close() -> void:
	day = Day.new()
	day.f = f
	day.V = V
	MoversView.on = true
	m.get_viewport().disable_3d = true
	Growth.speed = "normal"
	await _settled()
	f.set_tool("select")
	if not QA.has("nobody"):
		_is(await _follow("p1"), "somebody is followed")
		V._cursor(true)
	await _frames(30)
	var kept := Array(Closing.new().kept()).filter(func(k): return not k.ends_with("_qa_now"))   # (that is this script)
	_is(kept.is_empty(), "nothing is kept that crashes the closing: " + ", ".join(kept))
	print("DAY1E closing with: %s  (%d wrong)" % [V.said, bad])
	var tree: SceneTree = m.get_tree()
	tree.root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	tree.quit(bad)
