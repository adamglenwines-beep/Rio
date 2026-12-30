extends "res://tests/qa/stories.gd"
## Part N, batch 3 (Adam's feedback on v1.455): boats sail at a real speed (N34, N36) and a town being built can be sent goods (N37), played with the
## real mouse and keys. The picture of the town is off (a frame then takes milliseconds), the panels are not. Needs a window (xvfb-run is enough):
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/sea_trips.gd --parts=N34
## --out=<dir>: a picture of each panel; --look: with the town in it (slow without a graphics card).

var out := ""
var pt                                   # the hands: tests/play/play_test.gd


func title() -> String:
	return "Sea trips"


func parts() -> Array:
	return ["N34", "NIGHT", "GONE", "LATE", "N37"]                        # (GONE and LATE before N37: all use the spring on Gorgona, and N37 founds a town there)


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
	for part in parts() if want.is_empty() else Array(want):
		if after.has("part") and part != str(after.part):
			continue
		fails = PackedStringArray(after.get("fails", []))
		await call("_" + part)
		if not loading.is_empty():                               # a saved game is being loaded: this script starts again, at this part
			loading.merge({"part": part, "bad": bad, "fails": fails})
			f.load_game(str(loading.slot))
			return
		after = {}
		bad += 0 if fails.is_empty() else 1
		print("%s %s: %s" % [title(), part, "passed" if fails.is_empty() else "FAILED: " + "; ".join(fails)])
	print("%s: done, %d failed" % [title(), bad])
	m.get_tree().quit(0 if bad == 0 else 1)


func _panel(tag: String) -> void:
	if out == "":
		return
	await _frames(3)
	await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(out.path_join(tag + ".png"))


func _toast() -> String:
	return str(f.game_ui.toast_label.text) if f.game_ui.toast_panel.visible else ""


## All a town has of a good of the stock: in its store houses, on its quay, at the makers' doors, on the way.
func _has(tid: int, good: String) -> int:
	return int(Towns.book(tid).stock.get(good, 0)) + int(StockLive.outside(LiveFish.towns[tid]).get(good, 0))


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
	var dir := (d.get("dir", Vector2.RIGHT) as Vector2).normalized()
	for i in 30:                                                # (a crew unloading or a porter may be just there: a little later, and a step aside)
		if f.picker.visible:
			await pt._in_key(KEY_ESCAPE)
			await _secs(3.0)
		var on: Vector2 = dir * float([4.0, 2.0, 6.0, 8.0, 0.5][i % 5]) + dir.orthogonal() * float([0.0, 1.0, -1.0][i / 5 % 3])
		await pt._in_click(pt._in_at((d.at as Vector2) + on))
		await _frames(3)
		if f.picker.visible and f.picker_box.find_child("DockTab_boats", true, false) != null:
			break
	if f.picker_box.find_child("DockTab_boats", true, false) == null:
		await _panel("no-dock-card")
	check(f.picker.visible and f.picker_box.find_child("DockTab_boats", true, false) != null, "a click on the dock opens its card")


## UI5: a click on the island on the dock card's chart, then on the green button under it.
func _explore(isle: String) -> bool:
	var c := f.picker_box.find_child("SeaChart", true, false) as SeaChart
	for d in c.dark:
		if str(d.isle) == isle:
			await pt._in_click(c.get_global_transform() * c.to_px(d.at))
			await _frames(3)
			var go := f.picker_box.find_child("ExploreSend", true, false) as Button
			return go != null and not go.disabled and await pt._in_press("ExploreSend", f.picker_box)
	return false


## An exploring boat: it is there when it says, off the island for a moment, home when it says; saved and loaded on its way.
func _N34() -> void:
	var isle := "gorgona"
	if after.is_empty():
		f.game_ui.set_speed(0) if f.game_ui.has_method("set_speed") else null
		Coin.purse = maxi(Coin.purse, 60)
		await _dock_card(0)
		await pt._in_press("DockTab_boats", f.picker_box)
		check(await _explore(isle), "the button that sends a boat to Gorgona")
		var said := _toast()
		print("  the message: %s" % said)
		check(said.contains("There today, about ") or UnknownSea.on() and said.contains("Home "), "the message says when it is there, or under the fog (FOG1) when it is home (%s)" % said)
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
	check(Chart.known(isle) and (_toast().contains("Gorgona") or preload("res://scripts/land_ahoy.gd").told(isle)), "then it is, and the game says so at once, in words or with its round button (AHOY1) (known %s, %s)" % [Chart.known(isle), _toast()])
	await _panel("n34-there")
	await _secs(Chart.whole(t2) - float(t2.gone) - 2.0)
	check(Chart.trips.size() == 1, "not home yet")
	await _secs(4.0)
	check(Chart.trips.is_empty() and Chart.boats_away(0).is_empty(), "home when it said, and free for the next trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/qa_sea.save"))


## Boats that are out over a dawn (the judge of 27 Dec: script errors in sea_traffic.gd, whenever a boat was still on its way home at sunrise): one to Gorgona
## in the late afternoon, a second one to Giannutri, saved and loaded in the night, until both are home. The ways of all boats must be worked out again.
func _NIGHT() -> void:
	var day := float(Coin.cfg.rent.every_seconds)
	if after.is_empty():
		for n in ["gorgona", "giannutri"]:
			Chart.seen.erase(n)
		Coin.purse = maxi(Coin.purse, 200)
		Boatyard.add(f.boat_book(0), "gozzo")
		f.set_speed("slow")
		while f.day_phase() < 0.72 or f.day_phase() > 0.75:
			await _secs(5.0)
		await _dock_card(0)
		await pt._in_press("DockTab_boats", f.picker_box)
		check(await _explore("gorgona") and await _explore("giannutri"), "two boats are sent in the late afternoon")
		await pt._in_key(KEY_ESCAPE)
		if Chart.trips.size() < 2:
			check(false, "two boats are out (%d)" % Chart.trips.size())
			return
		check((Chart.trips[0].a as Vector2).distance_to(Chart.trips[1].a) > 8.0, "they leave from two places")
		while f.day_phase() < 0.93:
			await _secs(5.0)
		f.save_game("qa_sea")
		loading = {"slot": "qa_sea"}
		return
	check(Chart.trips.size() == 2, "after loading both are still at sea")
	var home := 0
	var dawns := 0
	var was := {}
	var far := 0.0
	var t0 := Coin.clock
	while not Chart.trips.is_empty() and dawns < 3:
		var over: bool = Chart.trips.any(func(t): return float(t.gone) > Coin.clock)
		await _secs(0.5)
		if Coin.clock < t0:
			dawns += 1
			print("  dawn: %s" % [Chart.trips.map(func(t): return "%s, %.0f of %.0f s" % [t.isle, float(t.gone), Chart.whole(t)])])
		t0 = Coin.clock
		for k in f._voyage_boats:
			var at: Vector3 = f._voyage_boats[k].position
			if was.has(k):
				far = maxf(far, at.distance_to(was[k]))
			was[k] = at
		if over and Coin.clock > 60.0 and Coin.clock < 61.0:
			check(f.boat_ways()._doing == null or f.boat_ways()._doing._jobs.size() > 0, "the ways of the new day are being worked out")
	f.boat_ways().look(true)
	check(dawns >= 1 and Chart.trips.is_empty(), "both are home, after %d dawns" % dawns)
	check(f.boat_ways()._doing == null and f.boat_ways().plan != null, "every boat has its way for the day")
	check(far < 3.0 * 0.5 * 2.0, "no boat jumps (the longest step in half a second: %.1f m)" % far)
	check(Chart.known("gorgona") and Chart.known("giannutri"), "both islands are charted")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://saves/qa_sea.save"))


## The well of a town being built is taken away while boats of its routes are on their way there: the routes are gone at once, all they had aboard is
## back in the town, and the boats turn round where they are and sail home.
func _GONE() -> void:
	Chart.see("gorgona")
	var b := Towns.book(0)
	b.stock["stone"] = 200
	b.purse = 900
	while Routes.from_town(0).size() > 2:
		Routes.remove(int(Routes.from_town(0)[-1].id), Towns.books)
	for i in 5:
		Boatyard.add(f.boat_book(0), "gozzo")
	var at := Vector2(18.0, -529.0)
	await _build_on("fountain", at)
	await _send(4, 10, 6)
	await pt._in_key(KEY_ESCAPE)
	var tids: Array = f.town_sites().keys()
	check(tids.size() == 1, "a town is being built")
	if tids.is_empty():
		return
	var tid: int = tids[0]
	var n0 := Routes.list.size()
	for g in ["stone", "coin"]:
		var got: Dictionary = Routes.add(0, tid, g, "gozzo", f.docks_by_town(), {"site": true})
		check(str(got.why) == "", "a route for %s (%s)" % [g, got.why])
	f.set_speed("slow")
	var r: Dictionary = Routes.list[-2]
	for i in 3000:
		await _secs(1.0)
		var node: Node3D = f._route_boats.get(int(r.id))
		if bool(r.get("sails", false)) and node != null and node.has_meta(&"way_now") and node.get_meta(&"way_now")[2] == "out" and float(node.get_meta(&"way_now")[1]) >= 0.5:
			break
	var stone := _has(0, "stone") + int(r.get("aboard", 0))
	var wood := _has(0, "wood") + int(f.town_sites()[tid].site.get("wood", 0))   # (START1)
	var ids: Array = Routes.list.slice(n0).map(func(x): return int(x.id))
	var seen := {}
	for id in ids:
		seen[id] = f._route_boats[id].position
	print("  on the way there: %s" % [Routes.list.slice(n0).map(func(x): return "%d %s aboard" % [int(x.get("aboard", 0)), x.good])])
	var there: Dictionary = f.town_sites()[tid]
	stone += int(there.site.stone)
	await pt._in_look(at, 60.0)
	await pt._in_click(pt._in_at(at))
	await _frames(4)
	print("  the well's card: %s" % [f.picker_box.find_children("*", "Button", true, false).map(func(q): return (q as Button).text)])
	for c in f.picker_box.find_children("*", "Button", true, false):
		if (c as Button).text.contains("Delete"):
			await pt._in_click(c.get_global_rect().get_center())
			break
	await _frames(4)
	if f.game_ui.get_node_or_null("AskBox") != null:           # (N32: the question before it goes)
		await pt._in_press("Answer0", f.game_ui.get_node("AskBox"))
		await _frames(4)
	check(f.town_sites().is_empty(), "the well is taken away (%s)" % f.note)
	check(Routes.list.size() == n0, "its routes are gone at once")
	check(_has(0, "stone") == stone, "all the stone is back in the town, on its quay or in its store (%d of %d)" % [_has(0, "stone"), stone])
	check(_has(0, "wood") == wood, "and all the wood (%d of %d)" % [_has(0, "wood"), wood])
	var homing := Chart.trips.filter(func(t): return t.has("home"))
	check(homing.size() == 2, "both boats sail home")
	for t in homing:
		var node2: Node3D = f._voyage_boats.get("x%d" % int(t.id))
		check(node2 != null and node2.position.distance_to(seen[int(t.home)]) < 6.0, "from where they are")
	await _dock_card(0)
	await pt._in_press("DockTab_boats", f.picker_box)
	await _panel("gone-boats")
	await pt._in_key(KEY_ESCAPE)
	var was := {}
	var far := 0.0
	var secs := 0.0
	while Chart.trips.any(func(t): return t.has("home")) and secs < 1500.0:
		await _secs(0.5)
		secs += 0.5
		for k in f._voyage_boats:
			var p: Vector3 = f._voyage_boats[k].position
			if was.has(k):
				far = maxf(far, p.distance_to(was[k]))
			was[k] = p
	check(secs < 1500.0 and far < 3.0, "they are home after %.0f s, and none jumps (%.1f m in half a second)" % [secs, far])


## LH1: a founding boat that would be there after dark: a place still being built has no light, so it lies off until the morning, also when the game is saved and loaded meanwhile. Then it lands with all it has.
func _LATE() -> void:
	if after.is_empty():
		Chart.see("gorgona")
		Towns.book(0).stock["stone"] = 200
		Towns.book(0).purse = 900
		Boatyard.add(f.boat_book(0), "gozzo")
		while f.day_phase() < 0.56 or f.day_phase() > 0.6:
			await _secs(2.0)
		await _build_on("fountain", Vector2(18.0, -529.0))
		await _send(4, 10)
		await pt._in_key(KEY_ESCAPE)
		var waits := 0
		while Voyages.list.any(func(v): return v.has("loading")) and waits < 600:
			await _secs(1.0)
			waits += 1
		if Voyages.list.size() != 1:
			check(false, "one boat is under way (%d)" % Voyages.list.size())
			return
		var v: Dictionary = Voyages.list[0]
		check(v.has("lies") and str(f.note).contains("tomorrow"), "it will be there after dark, and says so (%s)" % str(f.note))
		var day: float = f.day_phase()
		while f.day_phase() >= day and f.day_phase() < 0.985:
			await _secs(2.0)
		check(Voyages.list.size() == 1 and v.has("lies") and float(v.gone) >= float(v.lies.reach) and float(v.gone) < float(v.lies.go), "it lies off (%.0f s under way, there at %.0f, in from %.0f)" % [float(v.gone), float(v.lies.reach), float(v.lies.go)])
		f.save_game("qa_sea")
		loading = {"slot": "qa_sea"}
		return
	check(Voyages.list.size() == 1 and Voyages.list[0].has("lies"), "after loading it still lies there")
	await _frames(4)
	var n: Node3D = f._voyage_boats.get(str(int(Voyages.list[0].id)))
	check(n != null and Vector2(n.position.x, n.position.z).distance_to(Voyages.list[0].lies.at) < 0.5 and n.has_node("MooringLine"), "at its anchor")
	var secs := 0.0
	var far := 0.0
	var was = null
	while not Voyages.list.is_empty() and secs < 400.0:
		await _secs(0.5)
		secs += 0.5
		n = f._voyage_boats.get(str(int(Voyages.list[0].id))) if not Voyages.list.is_empty() else null
		if n != null:
			if was != null:
				far = maxf(far, n.position.distance_to(was))
			was = n.position
	var sites: Dictionary = f.town_sites()
	check(Voyages.list.is_empty() and f.day_phase() < 0.12 and far < 3.0, "it lands soon after first light (%.3f of the day) and does not jump (%.1f m)" % [f.day_phase(), far])
	check(sites.size() == 1 and int(sites.values()[0].site.stone) == 4 and int(sites.values()[0].site.coin) == 10, "with all it had aboard (%s)" % str(sites.values().map(func(x): return x.site)))
	if not sites.is_empty():                                    # (the place is free again for the next part)
		f.remove_service(sites.values()[0].at, sites.values()[0])
		await _frames(10)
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
	var at := Vector2(18.0, -529.0)
	await _build_on("fountain", at)                             # UI6: the well over the sea opens the dock card's New town page with that spring
	await _send(4, 10, int(Founding.needs().wood))              # (START1: and the wood of the first store; the routes bring the rest)
	check(Voyages.list.size() == 1, "the first boat is ordered with the well's stone (%s)" % str(f.note))
	await pt._in_key(KEY_ESCAPE)
	var tids: Array = f.town_sites().keys()
	check(tids.size() == 1, "a town is being built")
	if tids.is_empty():
		return
	var tid: int = tids[0]
	# (c) the second boat, from the site's own card
	f._fill_service_popup(f.town_sites()[tid])
	await _frames(3)
	check(await pt._in_press("SendBoat", f.picker_box), "the site's card offers to send boats")
	print("  what it still wants: ", f.fleet_plan.get("need", {}))
	check(int(f.fleet_plan.get("need", {}).get("stone", 0)) == int(f.site_wants_left(tid).get("stone", 0)), "the New town page says what the town being built still wants")
	await _panel("n37-page")
	await _send(2, 0)
	check(Voyages.list.size() == 2 and f.fleet_plan.is_empty(), "it sails to the same place (%s)" % _toast())
	# (a) a route, from the day the building begins
	var n0 := Routes.list.size()
	var says: String = await pt._in_route(tid, "stone", "gozzo")
	check(int(f.route_pick.to) == tid, "the town being built is on the list of places for a route")
	var wants: Node = f.picker_box.find_child("RouteSite", true, false)
	check(wants != null, "and the box says what it still wants")
	await _panel("n37-route")
	var there: String = str(pt._in_said.get("RouteBoat_gozzo", ""))
	print("  the route's page: %s; %s" % [says, there])
	check(there.contains("There") and there.contains(":"), "it says when its boat is there")
	await pt._in_press("RouteAdd", f.picker_box)
	check(Routes.list.size() == n0 + 1, "a stone route to it is set up by gozzo (%s)" % says)
	says = await pt._in_route(tid, "coin", "gozzo")
	await pt._in_press("RouteAdd", f.picker_box)
	check(Routes.list.size() == n0 + 2, "and one for coin (%s)" % says)
	await pt._in_key(KEY_ESCAPE)
	# the boats land at their own time
	var site: Dictionary = f.town_sites()[tid].site
	var t0 := Coin.clock
	var waits := 0
	while Voyages.list.any(func(v): return v.has("loading")) and waits < 600:   # (O11 step 7: carriers bring their loads to the quay first)
		await _secs(1.0)
		waits += 1
	print("  loaded after %d s: %s" % [waits, f.note])
	check(waits < 600, "both boats are loaded")
	await _secs(maxf(float(Voyages.list[0].secs), float(Voyages.list[1].secs)) + 1.0)
	check(int(site.stone) == 6 and int(site.coin) == 10, "both boats have landed (%d stone, %d coin)" % [int(site.stone), int(site.coin)])
	var day := 0
	var beached := false
	while f.town_sites().has(tid) and day < 20:                 # (START1: 8 stone more)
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
	var stones := [int(Towns.book(tid).stock.get("stone", 0))]
	for i in 3:
		await _secs(float(Coin.cfg.rent.every_seconds) * (1.1 if i == 0 else 1.0))   # (LH1: from the second day on the boat has lain off its harbour in the night and is a little later)
		stones.append(int(Towns.book(tid).stock.get("stone", 0)))
	print("  the new town's stone, day by day, with %d families: %s; %s" % [Play.families(tid), stones, f.route_lines(Routes.list[n0], f.town_names()).replace("\n", " / ")])
	check(Routes.list.size() == n0 + 2 and stones[1] > stones[0] and stones[2] > stones[1] and stones[3] > stones[2], "the routes go on: its stone grows every day (%s)" % [stones])


## So much taken for a new town, on the dock's New town page, and Set sail.
func _send(stone: int, coin: int, wood := 0) -> void:
	for want in [["stone", stone], ["coin", coin], ["wood", wood], ["food", 0], ["settlers", 1]]:
		for i in 40:
			var P: Dictionary = f.fleet_plan
			var now := int(P.get("settlers", 0)) if want[0] == "settlers" else int(P.get("take", {}).get(want[0], 0))
			if now == int(want[1]) or not await pt._in_press(("Less_" if now > int(want[1]) else "More_") + str(want[0]), f.picker_box):
				break
	await _panel("n37-load")
	check(await pt._in_press("SetSail", f.picker_box), "Set sail (%s)" % _toast())


## The well on a spring, from the Build menu, by clicks.
func _build_on(kind: String, at: Vector2) -> void:
	if f.picker.visible and f.picker_box.find_child("ChooseSpring", true, false) != null:   # UI1: the dock card hides the tools; its button takes the well in hand
		check(await pt._in_press("ChooseSpring", f.picker_box) and f.tool == "place" and Towns.is_well(str(f.place_kind)) and not f.picker.visible, "Choose a spring: the card goes and the well is in hand")
	await pt._in_look(at, 60.0)
	var why: String = await pt._in_build(kind)
	check(why == "", "the Build menu: " + why)
	await pt._in_click(pt._in_at(at))
	await _frames(4)
	f.finish_steps()
	if not f.picker.visible:                                    # (over the sea the dock card opens)
		await pt._in_key(KEY_ESCAPE)
