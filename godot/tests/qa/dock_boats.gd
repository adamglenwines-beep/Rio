extends "res://tests/qa/dock_card.gd"
## UI5 (28 Dec 2026): the Boats page of the dock card with real clicks: every sort of row, the chart, Take off route, Show me, exploring, ordering with every reason for
## refusing, an outpost, founding, three towns, saved and loaded.
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/dock_boats.gd
## --out=<dir>: pictures; --look: with the town behind it; --parts=BOATS,...

func title() -> String:
	return "Boats page"


func parts() -> Array:
	return ["BOATS", "ORDER", "EXPLORE", "STILL", "CAMP", "FOUND"]


func page() -> DockBoats:
	return box().page as DockBoats


func rows(job := "") -> Array:
	return page().rows.filter(func(r): return job == "" or r.job == job)


func _open(a: int) -> void:
	await _dock_card(a)
	await press("DockTab_boats")


func row(r: Dictionary) -> String:
	return "Boat_" + str(r.key).validate_node_name()


## A row further down is brought into sight with the wheel first.
func _wheel(nm: String) -> void:
	var sees := (at("List").get_parent() as Control).get_global_rect()
	for i in 20:
		var c := at(nm)
		if c == null or sees.grow(1.0).encloses(c.get_global_rect()):
			return
		await pt._in_click(sees.get_center(), MOUSE_BUTTON_WHEEL_DOWN if c.get_global_rect().end.y > sees.end.y else MOUSE_BUTTON_WHEEL_UP)
		await _frames(2)


func press(nm: String) -> bool:
	if nm.begins_with("Boat_"):
		await _wheel(nm)
	return await super(nm)


func point(nm: String) -> void:
	if nm.begins_with("Boat_"):
		await _wheel(nm)
	await super(nm)


## A click on the chart, at a boat's mark, an island or a town.
func on_chart(px: Vector2) -> void:
	var c: SeaChart = box().chart
	await pt._in_click(c.get_global_transform() * px)
	await _frames(3)


func mark_of(id: String) -> String:
	for k in page()._marks:
		if page()._marks[k].any(func(x): return x[1] == id):
			return k
	return ""


func said(r: Dictionary) -> String:
	return "%s x%d: %s | %s | %s %s" % [r.key, r.boats.size(), r.title, r.sub, r.good, r.n]


func foot() -> String:
	return _texts("Foot") + " " + " ".join(at("Foot").find_children("*", "Button", true, false).map(func(b): return "[%s]" % b.text))


func _BOATS() -> void:
	var a: int = Towns.ids()[0]
	for i in 2:
		Boatyard.add(f.boat_book(a), "gozzo")
	await _open(a)
	await _panel("boats_dawn")
	print("  dawn: ", rows().map(said))
	await pt._in_key(KEY_ESCAPE)
	await _secs(float(Coin.cfg.rent.every_seconds) * 0.22)
	await _open(a)
	await _panel("boats_day")
	for r in rows():
		print("  ", said(r), "  ", r.boats.map(func(b): return "%s %s" % [b.where, b.text]))
	var n := 0
	for r in rows():
		n += r.boats.size() if r.job != "build" else 0
	var own := 0
	for k in f.boat_book(a).boats:
		own += int(f.boat_book(a).boats[k])
	print("  the town owns %d, the page shows %d" % [own, n])
	for job in ["free", "fish", "route"]:
		check(not rows(job).is_empty(), "a row for " + job)
	check(rows("fish").all(func(r): return r.sub.begins_with("Home") or r.sub.begins_with("Out about")), "fishing says when it is home")
	# every row by a click: marked, and its buttons
	for r in rows():
		check(await press(row(r)), "row " + r.key)
		check(f.dock_boat == r.key and page().picked().get("key", "") == r.key, "it is picked: %s, not %s" % [r.key, f.dock_boat])
		check(at("BoatOff") != null if r.job == "route" else at("BoatOff") == null, "Take off route only for a route's boat")
		check(at("BoatExplore") != null if r.job == "free" else at("BoatExplore") == null, "Explore only for a free one")
		check(at("BoatShow") != null, "Show me")
		check(box().chart.boats.any(func(b): return b.lit), "its boats are marked on the chart")
		await point(row(r))
		print("  ", r.key, " -> ", foot(), " | box: ", hint())
	await _panel("boats_hint")
	# every boat on the chart by a click
	for k in page()._marks.keys():
		if not page()._marks.has(k):
			continue
		var b: Dictionary = box().chart.boats.filter(func(x): return x.id == k)[0]
		await on_chart(box().chart.boat_px(b))
		check(page()._marks.get(k, [[f.dock_boat]]).any(func(x): return x[0] == f.dock_boat), "a click on the boat %s picks its row (%s)" % [k, f.dock_boat])
	for t in box().chart.towns:
		var m: Vector2 = box().chart.to_px(t.at)
		check(box().chart.boats.all(func(b): return not b.has("beside") or box().chart.boat_px(b).distance_to(m) > 34.0), "no boat in harbour lies on the ring of %s" % t.name)
	# nothing is made anew while nothing changes, and the boats move
	var node := at("List").get_child(0)
	var was := str(box().chart.boats)
	await _secs(5.0)
	for i in 40:
		await _frames(1)
	check(str(box().chart.boats) != was, "the boats move on the chart")
	check(is_instance_valid(node), "the rows are not made anew for that")
	# Show me
	var sea: Dictionary = rows("route").filter(func(r): return r.boats[0].where == "sea")[0]
	await press(row(sea))
	var there: Vector2 = page().one().at
	await press("BoatShow")
	check(not f.picker.visible and Vector2(m.cam.target.x, m.cam.target.z).distance_to(there) < 5.0, "Show me: the card goes and the camera is there")
	await _panel("boats_shown")
	# Take off route: at sea it sails home first
	await _open(a)
	sea = rows("route").filter(func(r): return r.boats[0].where == "sea")[0]
	await press(row(sea))
	await point("BoatOff")
	print("  Take off: ", hint())
	var id: int = page().one().route.id
	var n0 := Routes.list.size()
	await press("BoatOff")
	check(Routes.list.size() == n0 - 1 and not Routes.list.any(func(r): return int(r.id) == id), "Take off route: it is off")
	check(rows("home").size() == 1, "and sails home: %s" % [rows("home").map(said)])
	await _panel("boats_off")
	# until night: all at home
	await pt._in_key(KEY_ESCAPE)
	await _secs(float(Coin.cfg.rent.every_seconds) * 0.45)
	await _open(a)
	print("  evening: ", rows().map(said))
	await _panel("boats_evening")
	await pt._in_key(KEY_ESCAPE)


func _ORDER() -> void:
	var a: int = Towns.ids()[0]
	var b: int = Towns.ids()[1]
	var A: Dictionary = f.boat_book(a)
	Boatyard.orders(A).clear()
	A.stock["wood"] = 30
	A.purse = 300
	await _open(a)
	print("  yards: ", DockFacts.yards(f, a), " wrights ", f.boatwrights(a).size(), " ", f.boatwrights(b).size())
	if f.boatwrights(a).is_empty():
		await point("OrderBoat")
		print("  no boatwright: ", hint())
		check(at("OrderBoat").disabled or DockFacts.no_order(f, b) == "", "with nobody to build it cannot be ordered")
		await _panel("order_no_wright")
		await pt._in_key(KEY_ESCAPE)
		var free: Array = f.plots.houses.filter(func(h): return h.kind != "annex" and int(h.get("town", 0)) == a and str(h.get("use", "home")) == "fishing")
		print("  fishing houses: ", free.size())
		_spare_family(a)
		await _open(a)
	check(not at("OrderBoat").disabled, "Order a boat can be pressed (%s)" % DockFacts.no_order(f, a))
	await press("OrderBoat")
	check(at("NewBoat") != null, "its box opens")
	await _panel("order_box")
	check(int(f.order_pick.town) == a, "for the card's own town")
	# the kinds, how many, need and have
	for k in Boatyard.cfg.build:
		await press("OrderKind_" + k)
		check(str(f.order_pick.kind) == k and at("Need_wood").text == str(int(Boatyard.cfg.build[k].wood)) and at("Need_coin").text == str(int(Boatyard.cfg.build[k].coin)), "%s: %s wood, %s coin: %s" % [k, at("Need_wood").text, at("Need_coin").text, _texts("OrderGo")])
	await press("OrderKind_gozzo")
	await press("OrderMore")
	await press("OrderMore")
	check(at("Need_wood").text == "6" and _texts("OrderMany") == "3", "three gozzi take 6 wood (%s)" % at("Need_wood").text)
	await press("OrderMore")
	await press("OrderMore")
	await point("OrderMore")
	check(_texts("OrderMany") == "4" and hint().contains("the most"), "four at most: " + hint())
	await press("OrderFewer")
	await press("OrderFewer")
	await press("OrderFewer")
	await point("OrderFewer")
	check(hint() == "One at least", hint())
	# not enough
	A.purse = 2
	await _secs(0.5)
	for i in 30:
		await _frames(1)
	check(at("OrderGo").disabled and _texts("OrderGo") == "Not enough coin", "coin short, seen while the box is open: " + _texts("OrderGo"))
	await _panel("order_short")
	A.purse = 300
	A.stock["wood"] = 1
	await press("OrderKind_tartana")
	await point("OrderGo")
	check(_texts("OrderGo") == "Not enough wood" and hint() == "Not enough wood", "wood short: " + hint())
	A.stock["wood"] = 30
	await press("OrderKind_tartana")
	# ordering
	var says := _texts("OrderGo")
	await press("OrderGo")
	check(Boatyard.orders(A).size() == 1 and str(A.boat_orders[0].kind) == "tartana" and A.purse == 290, "it is ordered: %s, %d coin left" % [A.boat_orders, A.purse])
	check(at("NewBoat") == null and rows("build").size() == 1 and page().picked().job == "build", "the box goes, its row is picked: %s (%s)" % [rows("build").map(said), says])
	await _panel("order_done")
	await point(row(rows("build")[0]))
	print("  box: ", hint())
	await press("OrderBoat")
	await press("OrderKind_gozzo")
	await press("OrderMore")
	await press("OrderMore")
	print("  three more: ", _texts("OrderGo"))
	await press("OrderGo")
	check(Boatyard.orders(A).size() == 4, "three more: four on order")
	print("  ", rows("build").map(said))
	check(rows("build").all(func(r): return r.sub != "Waits for wood") or rows("build").filter(func(r): return r.pic == "gozzo" and r.sub == "Waits for wood").size() <= 1, "those that wait for wood share a row")
	check(DockFacts.no_order(f, a).contains("the most"), "orders full: " + DockFacts.no_order(f, a))
	var sees := (at("List").get_parent() as Control).get_global_rect()
	check(sees.encloses((at(row(page().picked())) as Control).get_global_rect()), "the new row is in sight")
	await _panel("order_full")
	# the second town with no boatyard, then only that one
	var yards: Array = f.services.filter(func(s): return str(s.kind) == "boatyard")
	for y in yards:
		if int(y.town) == b:
			f.services.erase(y)
	f.refresh(false)
	Boatyard.orders(A).resize(2)
	await press("DockTab_boats")
	await press("OrderBoat")
	check(at("OrderTown_%d" % b).disabled, "the town without a boatyard is grey")
	await point("OrderTown_%d" % b)
	check(hint() == "No boatyard", "and says why: " + hint())
	await _panel("order_no_yard")
	await press("OrderTown_%d" % b)
	check(int(f.order_pick.town) == a, "it cannot be picked")
	await press("CloseNewBoat")
	check(at("NewBoat") == null, "its cross closes the box")
	for y in yards:
		f.services.erase(y)
	f.refresh(false)
	await press("DockTab_boats")
	await point("OrderBoat")
	check(at("OrderBoat").disabled and hint() == "No boatyard", "no yard anywhere: grey, %s" % hint())
	check(rows("build")[0].sub == "No boatyard", "and what was on order waits: %s" % [rows("build").map(said)])
	await _panel("order_none")
	for y in yards:
		f.services.append(y)
	f.refresh(false)
	# built: it is the town's
	var had := int(A.boats.get("tartana", 0))
	for i in 12:
		await _secs(float(Coin.cfg.rent.every_seconds) * 0.5)
		if i % 2 == 0:
			print("  day %d: " % (i / 2), DockFacts.boats(f, a).filter(func(r): return r.job == "build").map(said), " ", A.boat_orders)
		if int(A.boats.tartana) > had:
			break
	check(int(A.boats.tartana) == had + 1, "the tartana is built")
	if f.picker.visible:
		await pt._in_key(KEY_ESCAPE)


## A family with no job, so that somebody can build boats (one fishing house becomes a plain home).
func _spare_family(tid: int) -> void:
	for h in f.plots.houses:
		if h.kind != "annex" and str(h.get("use", "home")) == "fishing" and int(h.get("town", 0)) == tid:
			h.use = "home"
			f.refresh(false)
			if not f.boatwrights(tid).is_empty():
				return


func _EXPLORE() -> void:
	var a: int = Towns.ids()[0]
	if after.has("boat"):
		check(Chart.trips.size() == 1, "loaded: the boat is still away")
		await _open(a)
		check(rows("explore").size() == 1 and rows("explore")[0].sub == str(after.sub), "and says the same (%s, before %s)" % [rows("explore").map(said), after.sub])
		await press(row(rows("explore")[0]))
		await _panel("explore_loaded")
		var t: Dictionary = Chart.trips[0]
		await _secs(float(t.secs) - float(t.gone) + 3.0)
		for i in 30:
			await _frames(1)
		check(rows("explore")[0].sub.begins_with("Home") and Chart.known(str(after.isle)), "it has been there: %s" % [rows("explore").map(said)])
		await _panel("explore_back")
		await pt._in_key(KEY_ESCAPE)
		return
	Chart.seen.erase("palmaria")                                # (a second island to go to)
	Chart.version += 1
	Towns.book(a).purse = 3
	for k in ["gozzo", "tartana"]:
		Boatyard.add(f.boat_book(a), k)
	await _open(a)
	print("  ", rows().map(said))
	await press(row(rows("free").filter(func(r): return r.kind == "tartana")[0]))
	await press("BoatExplore")
	print("  ", foot(), " ", f.dock_isle)
	check(f.dock_isle != "" and foot().contains("Explore"), "Explore: an island is picked")
	check(at("ExploreSend").disabled and foot().contains("Not enough coin"), "with 3 coin it cannot sail")
	await _panel("explore_poor")
	Towns.book(a).purse = 200
	for i in 30:
		await _frames(1)
	check(not at("ExploreSend").disabled and _texts("ExploreSend") == "Send the tartana", "with 200 it can, and it is the tartana that was picked: " + _texts("ExploreSend"))
	var isle: String = f.dock_isle
	for d in box().chart.dark:
		if str(d.isle) != isle:
			await on_chart(box().chart.to_px(d.at))
			check(f.dock_isle == str(d.isle), "a click on another island picks that")
	await _panel("explore")
	print("  ", foot())
	isle = f.dock_isle
	Towns.book(a).purse = 8                                      # (too little for a house to be bettered with it in between)
	await press("ExploreSend")
	var left_over := int(Towns.book(a).purse)
	Towns.book(a).purse = 200
	check(Chart.going(isle) and left_over == 2 and str(Chart.trips[-1].boat) == "tartana", "it sails, for 6 coin (%d left, %s)" % [left_over, _toast()])
	check(page().picked().get("job", "") == "explore", "its row is picked: %s" % [rows("explore").map(said)])
	await _panel("explore_sent")
	for d in box().chart.dark:
		if str(d.isle) == isle:
			await on_chart(box().chart.to_px(d.at))
	check(f.dock_isle == "" and page().picked().get("job", "") == "explore", "a click on that island shows the boat that is on its way")
	# none free: one of the fishing boats goes; none at all: grey
	var B: Dictionary = f.boat_book(a).boats
	var left := {"gozzo": int(f.boats_used(a).gozzo), "tartana": int(f.boats_used(a).get("tartana", 0)), "leudo": 0}
	B.merge(left, true)
	var other := ""
	for d in box().chart.dark:
		if str(d.isle) != isle:
			other = d.isle
	page()._isle(other)
	await point("ExploreSend")
	print("  none free: ", other, " ", foot(), " ", B, " used ", f.boats_used(a), " held ", f.boats_held(a), " ", hint())
	check(_texts("ExploreSend") == "Send the gozzo" and hint() == "From the fishing", "none free: a fishing boat can go (%s)" % hint())
	await _panel("explore_fishing")
	B.merge(f.boats_held(a), true)
	B["gozzo"] = int(f.boats_held(a).get("gozzo", 0))
	for i in 30:
		await _frames(1)
	await point("ExploreSend")
	check(at("ExploreSend").disabled and hint() == "No boat free", "all on routes: %s" % hint())
	B["gozzo"] = 12
	await pt._in_key(KEY_ESCAPE)
	await _secs(20.0)
	var r: Dictionary = DockFacts.boats(f, a).filter(func(x): return x.job == "explore")[0]
	f.save_game("dockboats")
	loading = {"slot": "dockboats", "boat": true, "sub": r.sub, "isle": isle}


## A woodcutters' camp on another island: its boat out, there, on its way home, and home with wood.
func _CAMP() -> void:
	var a: int = Towns.ids()[0]
	for i in Island.isles:
		Chart.see(str(i.name))
	Boatyard.add(f.boat_book(a), "tartana")
	Towns.book(a).stock["stone"] = 100
	Towns.book(a).purse = 500
	Outposts.ready()
	var made := false
	var res: Array = Island.resources().filter(func(r): return str(r.kind) == "woods")
	res.sort_custom(func(x, y): return (x.at as Vector2).distance_to(f._dock_of(a).at) < (y.at as Vector2).distance_to(f._dock_of(a).at))
	for r in res:
		for i in 60:
			if made or f.isle_name_at(r.at) == f.isle_name_at(f._dock_of(a).at):
				break
			var q: Vector2 = (r.at as Vector2) + Vector2.from_angle(i * 2.4) * (2.0 + i * 0.7)
			var why: String = f.place_service("outpost", q)
			made = f.services.any(func(s): return s.has("outpost") and str(s.outpost.kind) == "woods")
			if i == 0 or made:
				print("  camp at ", r.name, ": ", why)
	check(made, "a camp stands")
	if not made:
		return
	f.outposts_day()
	var o: Dictionary = f.services.filter(func(s): return s.has("outpost"))[0].outpost
	var seen := {}
	for i in 24:
		await _secs(float(Coin.cfg.rent.every_seconds) / 24.0)
		var r: Dictionary = DockFacts.boats(f, a).filter(func(x): return x.job == "camp")[0]
		if not seen.has(r.sub.get_slice(" ", 0) + r.boats[0].where):
			seen[r.sub.get_slice(" ", 0) + r.boats[0].where] = said(r)
			await _open(a)
			await press("Boat_" + str(r.key).validate_node_name())
			await _panel("camp_%s_%s" % [r.sub.get_slice(" ", 0).to_lower(), r.boats[0].where])
			await pt._in_key(KEY_ESCAPE)
	print("  ", seen)
	check(seen.size() >= 4, "a camp's boat through its day")
	await _open(a)
	await _secs(3.0)
	await _frames(40)
	print("  ", said(rows("camp")[0]))
	await point(row(rows("camp")[0]))
	print("  its box: ", hint())
	o.workers = 0
	for i in 30:
		await _frames(1)
	check(rows("camp")[0].sub == "No workers", "with no workers: %s" % rows("camp")[0].sub)
	await pt._in_key(KEY_ESCAPE)


## A town is founded from the first: loaded, loading, at sea; then there are three towns, the third with no boatyard.
func _FOUND() -> void:
	var a: int = Towns.ids()[0]
	Chart.see("gorgona")
	var A := Towns.book(a)
	A.stock["stone"] = 200
	A.purse = 900
	Boatyard.add(f.boat_book(a), "gozzo", 2)
	Boatyard.add(f.boat_book(a), "leudo", 1)
	f.boat_load = {"from": a, "dock": f.sea_end_of(f._dock_of(a), 0.0), "boat": "leudo", "cargo": {"stone": 20, "coin": 60, "wood": 0, "food": 0}, "settlers": 1}
	f.refresh(false)
	await _open(a)
	check(rows("load").size() == 1, "a loaded boat: %s" % [rows("load").map(said)])
	await press("Boat_load")
	await _panel("found_loaded")
	print("  ", foot())
	await press("BoatNewTown")
	print("  tab ", f.dock_tab)
	check(f.dock_tab == "found", "its button opens New town")
	await pt._in_key(KEY_ESCAPE)
	await _build_on("fountain", Vector2(18.0, -529.0))
	check(Voyages.list.size() == 1, "it is sent (%s)" % f.note)
	if Voyages.list.is_empty():
		return
	await _open(a)
	print("  ", rows("found").map(said))
	check(rows("found").size() == 1 and rows("found")[0].sub == "Loading", "loading")
	await press(row(rows("found")[0]))
	await _panel("found_loading")
	var waits := 0
	while Voyages.list[0].has("loading") and waits < 900:
		await _secs(2.0)
		waits += 2
	await _secs(60.0)
	for i in 20:
		await _frames(1)
	print("  after %d s: " % waits, rows("found").map(said))
	check(rows("found")[0].sub.begins_with("There"), "at sea")
	await point(row(rows("found")[0]))
	print("  box: ", hint())
	check(hint().contains("Stone"), "its box lists the load: " + hint())
	await _panel("found_sea")
	await _secs(float(Voyages.list[0].secs))
	for i in 20:
		await _frames(1)
	print("  towns: ", Towns.ids().map(func(t): return Towns.book(t).name), " ", f.note)
	check(Towns.ids().size() == 3, "there are three towns")
	_spare_family(a)
	A.stock["wood"] = 40
	await _open(a)
	await press("OrderBoat")
	if at("NewBoat") != null:
		var c: int = Towns.ids()[-1]
		await point("OrderTown_%d" % c)
		check(at("OrderTown_%d" % c).disabled and hint() == "No boatyard", "the third has no boatyard: %s" % hint())
	await _panel("found_three")
	await pt._in_key(KEY_ESCAPE)
	await _open(Towns.ids()[1])
	print("  the second town: ", rows().map(said))
	await _panel("found_second")
	await pt._in_key(KEY_ESCAPE)


## The pictures for docs/progress (--look, the PC renderer): the page by day, an island, and the order box.
func _PICTURES() -> void:
	var a: int = Towns.ids()[0]
	var b: int = Towns.ids()[1]
	Boatyard.add(f.boat_book(a), "gozzo", 2)
	Boatyard.add(f.boat_book(a), "tartana")
	f.boat_book(a).stock["wood"] = 60
	Towns.book(a).purse = 180
	_spare_family(a)
	f.order_boat(a, "gozzo")
	await _secs(float(Coin.cfg.rent.every_seconds) * 0.3)
	await _open(a)
	await press(row(rows("route")[0]))
	await _frames(20)
	await _panel("ui5-boats")
	for d in box().chart.dark:
		await on_chart(box().chart.to_px(d.at))
	await _frames(10)
	await _panel("ui5-explore")
	for y in f.services.filter(func(s): return str(s.kind) == "boatyard" and int(s.town) == b):
		f.services.erase(y)
	await press("OrderBoat")
	await press("OrderKind_tartana")
	await point("OrderTown_%d" % b)
	await _frames(10)
	await _panel("ui5-order")


## A page made anew under a mouse that lies still says its word again.
func _STILL() -> void:
	var a: int = Towns.ids()[0]
	Chart.trips.clear()                                         # (EXPLORE's boat is still out)
	Chart.seen.erase("gorgona")
	Chart.version += 1
	await _open(a)
	Towns.book(a).purse = 200
	var B: Dictionary = f.boat_book(a).boats
	B.merge({"gozzo": int(f.boats_used(a).gozzo), "tartana": int(f.boats_used(a).get("tartana", 0)), "leudo": 0}, true)
	await _frames(30)
	page()._isle(str(box().chart.dark[0].isle))
	await point("ExploreSend")
	check(hint() == "From the fishing", "pointed at: " + hint())
	var made := at("ExploreSend").get_instance_id()
	Towns.book(a).purse = 190
	for i in 40:
		await _frames(1)
	check(at("ExploreSend").get_instance_id() != made, "the page is made anew when the purse changes")
	check(hint() == "From the fishing", "and says it again under a mouse that lies still: '%s'" % hint())
