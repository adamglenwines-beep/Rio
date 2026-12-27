extends "res://tests/qa/stories.gd"
## Part N, batch 3 (Adam's feedback on v1.455): boats sail at a real speed (N34, N36) and a town being built can be sent goods (N37), played with the
## real mouse and keys. The picture of the town is off (a frame then takes milliseconds), the panels are not. Needs a window (xvfb-run is enough):
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/sea_trips.gd --parts=N34
## --out=<dir>: a picture of each panel; --look: with the town in it (slow without a graphics card).

var out := ""
var pt                                   # the hands: tests/play/play_test.gd


func run(main) -> void:
	m = main
	f = m.field
	pt = m.play("play_test")
	out = QA.arg("out")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	m.get_viewport().disable_3d = not QA.has("look")
	Play.ready()
	var want := QA.arg("parts").split(",", false)
	after = loading
	loading = {}
	var bad := int(after.get("bad", 0))
	for part in ["N34", "N37"]:
		if not want.is_empty() and not part in want or after.has("part") and part != str(after.part):
			continue
		fails = PackedStringArray(after.get("fails", []))
		await call("_" + part)
		if not loading.is_empty():                               # a saved game is being loaded: this script starts again, at this part
			loading.merge({"part": part, "bad": bad, "fails": fails})
			f.load_game(str(loading.slot))
			return
		after = {}
		bad += 0 if fails.is_empty() else 1
		print("Sea trips %s: %s" % [part, "passed" if fails.is_empty() else "FAILED: " + "; ".join(fails)])
	print("Sea trips: done, %d failed" % bad)
	m.get_tree().quit(0 if bad == 0 else 1)


func _panel(tag: String) -> void:
	if out == "":
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(out.path_join(tag + ".png"))


func _toast() -> String:
	return str(f.game_ui.toast_label.text) if f.game_ui.toast_panel.visible else ""


## So many seconds of the game's clock, the way the game itself lets them pass.
func _secs(n: float) -> void:
	var left := n
	while left > 0.0:
		f._play_tick(minf(left, 0.5))
		left -= 0.5
	await _frames(2)


## The dock's card, by a click on its deck.
func _dock_card(tid: int) -> void:
	var d: Dictionary = f._dock_of(tid)
	await pt._in_look(d.at, 60.0)
	for out_m in [4.0, 2.0, 6.0, 8.0, 0.5]:                     # (somebody may stand or lie just there)
		await pt._in_click(pt._in_at((d.at as Vector2) + (d.get("dir", Vector2.RIGHT) as Vector2).normalized() * float(out_m)))
		await _frames(3)
		if f.picker.visible and f.picker_box.find_child("DockTab_boats", true, false) != null:
			break
	check(f.picker.visible and f.picker_box.find_child("DockTab_boats", true, false) != null, "a click on the dock opens its card")


## An exploring boat: it is there when it says, off the island for a moment, home when it says; saved and loaded on its way.
func _N34() -> void:
	var isle := "gorgona"
	if after.is_empty():
		f.game_ui.set_speed(0) if f.game_ui.has_method("set_speed") else null
		Coin.purse = maxi(Coin.purse, 60)
		await _dock_card(0)
		await pt._in_press("DockTab_boats", f.picker_box)
		check(await pt._in_press("Explore_" + isle, f.picker_box), "the button that sends a boat to Gorgona")
		var said := _toast()
		print("  the message: %s" % said)
		check(said.contains("There today, about "), "the message says when it is there")
		check(Chart.trips.size() == 1, "a boat is on its way")
		await _panel("n34-message")
		if Chart.trips.is_empty():
			return
		await _secs(60.0)
		var t: Dictionary = Chart.trips[0]
		var gone: float = SeaLanes.length(t.path) * float(Chart.at(t).get("t", (Chart.at(t).at as Vector2).distance_to(t.a) / maxf(1.0, SeaLanes.length(t.path))))
		print("  after a minute %.0f m of %.0f m" % [gone, SeaLanes.length(t.path)])
		check(gone > 100.0 and gone < 60.0 * SeaSpeed.pace(str(t.boat)), "after a minute it has come as far as a gozzo sails in one")
		check(f._voyage_boats.has("x%d" % int(t.id)), "and it is seen at sea")
		await _panel("n34-minute")
		f.save_game("qa_sea")
		loading = {"slot": "qa_sea", "gone": float(t.gone), "secs": float(t.secs)}
		return
	check(Chart.trips.size() == 1 and absf(float(Chart.trips[0].gone) - float(after.gone)) < 2.0, "after loading it is where it was")
	if Chart.trips.is_empty():
		return
	var t2: Dictionary = Chart.trips[0]
	await _secs(float(t2.secs) - float(t2.gone) - 2.0)
	check(not Chart.known(isle), "two seconds before its time the island is not charted yet")
	await _secs(4.0)
	check(Chart.known(isle) and _toast().contains("Gorgona"), "then it is, and the game says so at once (%s)" % _toast())
	await _panel("n34-there")
	await _secs(Chart.whole(t2) - float(t2.gone) - 2.0)
	check(Chart.trips.size() == 1, "not home yet")
	await _secs(4.0)
	check(Chart.trips.is_empty() and Chart.boats_away(0).is_empty(), "home when it said, and free for the next trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/qa_sea.save"))


## A town is begun on Gorgona by a boat with too little stone; a second boat goes to it from the dock's New town page, and a route brings the rest: it
## is on the list of places from the first day, lands on the beach, and the town is founded when it has everything.
func _N37() -> void:
	Chart.see("gorgona")
	var b := Towns.book(0)
	b.stock["stone"] = 200
	b.purse = 900
	while Routes.list.size() > 2:                               # (a town sends four routes at most)
		Routes.remove(int(Routes.list[-1].id), Towns.books)
	for i in 4:
		Boatyard.add(f.boat_book(0), "gozzo")
	var load := func(stone: int, coin: int) -> void:
		await _dock_card(0)
		await pt._in_press("DockTab_found", f.picker_box)
		for i in 6:
			if str(f.boat_plan_now().boat) == "gozzo":
				break
			await pt._in_press("BoatKind", f.picker_box)
		for want in [["stone", stone], ["coin", coin], ["wood", 0], ["food", 0], ["settlers", 1]]:
			for i in 40:
				var now := int(f.boat_plan_now().settlers) if want[0] == "settlers" else int(f.boat_plan_now().cargo.get(want[0], 0))
				if now == int(want[1]) or not await pt._in_press(("Less_" if now > int(want[1]) else "More_") + str(want[0]), f.picker_box):
					break
		await _panel("n37-load")
		check(await pt._in_press("BoatLoad", f.picker_box) and not f.boat_load.is_empty(), "the boat is loaded (%s)" % _toast())
	await load.call(4, 10)
	var at := Vector2(18.0, -529.0)
	await _build_on("fountain", at)
	check(Voyages.list.size() == 1, "the first boat sails with the well's stone (%s)" % str(f.note))
	var tids: Array = f.town_sites().keys()
	check(tids.size() == 1, "a town is being built")
	if tids.is_empty():
		return
	var tid: int = tids[0]
	# (c) the second boat, from the dock's New town page
	await _dock_card(0)
	await pt._in_press("DockTab_found", f.picker_box)
	var said := f.picker_box.find_child("Wants_%d" % tid, true, false) as Label
	check(said != null, "the New town page says what the town being built still wants")
	print("  the page: %s" % (said.text if said != null else ""))
	await _panel("n37-page")
	await load.call(2, 0)
	var to := f.picker_box.find_child("SendTo_%d" % tid, true, false) as Button
	check(to != null, "with a boat loaded the page offers to send it there")
	print("  the button: %s" % (to.text if to != null else ""))
	await _panel("n37-send")
	await pt._in_press("SendTo_%d" % tid, f.picker_box)
	check(Voyages.list.size() == 2 and f.boat_load.is_empty(), "it sails to the same place (%s)" % _toast())
	# (a) a route, from the day the building begins
	await pt._in_press("DockTab_routes", f.picker_box)
	for i in 6:
		if int(f.route_pick.to) == tid:
			break
		await pt._in_press("RouteTo", f.picker_box)
	check(int(f.route_pick.to) == tid, "the town being built is on the list of places for a route")
	for i in 12:
		if str(f.route_pick.good) == "stone":
			break
		await pt._in_press("RouteGood", f.picker_box)
	var hint := f.picker_box.find_child("RouteSite", true, false) as Label
	print("  the route's page: %s" % (hint.text if hint != null else ""))
	await _panel("n37-route")
	print("  how long: %s" % f.route_compare(0, tid, "stone", "gozzo"))
	check(f.route_compare(0, tid, "stone", "gozzo").contains("By sea: there about "), "the route's page says when its boat is there")
	var n0 := Routes.list.size()
	await pt._in_press("RouteAdd", f.picker_box)
	check(Routes.list.size() == n0 + 1, "a stone route to it is set up by gozzo (%s)" % str((f.picker_box.find_child("RouteAdd", true, false) as Button).text))
	for i in 12:
		if str(f.route_pick.good) == "coin":
			break
		await pt._in_press("RouteGood", f.picker_box)
	await pt._in_press("RouteAdd", f.picker_box)
	check(Routes.list.size() == n0 + 2, "and one for coin")
	await pt._in_key(KEY_ESCAPE)
	# the boats land at their own time
	var site: Dictionary = f.town_sites()[tid].site
	var t0 := Coin.clock
	await _secs(maxf(float(Voyages.list[0].secs), float(Voyages.list[1].secs)) + 1.0)
	check(int(site.stone) == 6 and int(site.coin) == 10, "both boats have landed (%d stone, %d coin)" % [int(site.stone), int(site.coin)])
	var day := 0
	var beached := false
	while f.town_sites().has(tid) and day < 12:
		await _secs(float(Coin.cfg.rent.every_seconds) * 0.05)
		for r in Routes.list.slice(n0):
			var node: Node3D = f._route_boats.get(int(r.id))
			if node != null and f.height(node.position.x, node.position.z) > -0.2 and f.moorings().spot("visit:%d" % int(r.id)).get("how", "") == "beach" and Vector2(node.position.x, node.position.z).distance_to(at) < 120.0:
				if not beached:
					await _panel("n37-beach")
				beached = true
		if Coin.clock < t0:
			day += 1
			print("  day %d: the site has %d stone and %d coin; %s" % [day, int(site.stone), int(site.coin), f.site_wants_line(tid) if f.town_sites().has(tid) else "founded"])
		t0 = Coin.clock
	if not beached:
		print("  no beach: %s, the boats at %s" % [Routes.list.slice(n0).map(func(r): return f.moorings().spot("visit:%d" % int(r.id)).get("how", "none")), Routes.list.slice(n0).map(func(r): return f._route_boats[int(r.id)].position if f._route_boats.has(int(r.id)) else null)])
	check(beached, "a gozzo is run up the beach there")
	check(not f.town_sites().has(tid) and bool(Towns.book(tid).founded), "with what the routes bring the town is founded (%s)" % str(f.note))
	await _panel("n37-founded")
	await _secs(float(Coin.cfg.rent.every_seconds) * 2.0)
	check(Routes.list.size() == n0 + 2 and int(Towns.book(tid).stock.get("stone", 0)) > 0, "the routes go on: %d stone in its stock" % int(Towns.book(tid).stock.get("stone", 0)))


## The well on a spring, from the Build menu, by clicks.
func _build_on(kind: String, at: Vector2) -> void:
	await pt._in_look(at, 60.0)
	var why: String = await pt._in_build(kind)
	check(why == "", "the Build menu: " + why)
	await pt._in_click(pt._in_at(at))
	await _frames(4)
	f.finish_steps()
	await pt._in_key(KEY_ESCAPE)
