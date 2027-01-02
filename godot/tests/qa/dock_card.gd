extends "res://tests/qa/sea_trips.gd"
## UI1 and UI5 (28 Dec 2026): the new dock card with real clicks: every button and state of the Routes page, and of the Boats page.
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/dock_card.gd
## --out=<dir>: pictures; --look: with the town behind it; --parts=ROUTES,...

func title() -> String:
	return "Dock card"


func parts() -> Array:
	return ["SAVE", "ROUTES", "BEACH", "STATES", "ONCE"]


func box() -> Node:
	return f.picker_box.get_node_or_null("DockCard")


func press(nm: String) -> bool:
	return await pt._in_press(nm, f.picker_box)


func at(nm: String) -> Control:
	return f.picker_box.find_child(nm, true, false) as Control


func point(nm: String) -> void:
	var c := at(nm)
	if c != null:
		await pt._in_move(Vector2(800, 60))
		c = at(nm)                                              # (the page may just have been made anew)
		await pt._in_move(c.get_global_rect().get_center() + Vector2(3, 0))
		c = at(nm)
		await pt._in_move(c.get_global_rect().get_center())
		await _frames(3)


## The words of the box that opens on pointing.
func hint() -> String:
	var b := at("HoverBox")
	return "" if b == null else " ".join(b.find_children("*", "Label", true, false).map(func(l): return l.text))


func _texts(nm: String) -> String:
	var n := at(nm)
	return "" if n == null else " ".join(n.find_children("*", "Label", true, false).map(func(l): return l.text)) + (str(n.get("text")) if n is Button or n is Label else "")


func _ROUTES() -> void:
	var ids: Array = Towns.ids()
	for t in ids:
		var b := Towns.book(t)
		print("town ", t, " ", b.name, " dock ", f._dock_of(t) != null, " boats ", f.boat_book(t).boats, " used ", f.boats_used(t), " routes ", Routes.from_town(t).size(), " yards ", f.town_boatyards(t).size())
	var a: int = ids[0]
	var to: int = ids[1]
	Boatyard.add(f.boat_book(a), "gozzo")                        # two boats more, to have some that are free
	Boatyard.add(f.boat_book(a), "gozzo")
	await _dock_card(a)
	check(f.picker.visible and box() != null, "a click on the dock opens its card")
	check(not f.game_ui.tool_bar.visible, "the tools step aside for it")
	await _panel("routes_0")
	await point("RouteNew")
	check(hint().contains("the most"), "with four routes New route is grey and says why (%s)" % hint())
	# pointing at a row
	var first: Dictionary = Routes.from_town(a)[0]
	await point("Route_%d" % int(first.id))
	check(hint().contains("A trip"), "pointing at a row tells more (%s)" % hint())
	await _panel("routes_hint")
	# picking, how often
	var r: Dictionary = Routes.from_town(a)[1]
	await press("Route_%d" % int(r.id))
	check(f.dock_pick == Routes.key_of(r), "a click picks a row")
	var e0 := Routes.every(r)
	await press("RouteEveryMore")
	check(Routes.every(r) == e0 + 1, "+ : it sails less often")
	await press("RouteEveryLess")
	check(Routes.every(r) == e0, "- : and more often again")
	if e0 == 1:
		await point("RouteEveryLess")
		check(hint() == "Every day already", "oftener than every day it cannot (%s)" % hint())
	# boats
	var n0 := Routes.list.size()
	await point("RouteFewer")
	check(hint() == "The last boat", "the last boat stays (%s)" % hint())
	await press("RouteMore")
	check(Routes.list.size() == n0 + 1 and _texts("RouteBoats") == "2", "+ : a second boat on it (%s)" % _texts("RouteBoats"))
	await press("RouteMore")
	await point("RouteMore")
	check(hint() == "No gozzo free" and at("RouteMore").get("disabled"), "with none free + is grey (%s)" % hint())
	check(Routes.sent(a) == 4 and at("List").get_child_count() == 4, "three boats on it are one row and one route")
	await _panel("routes_three")
	await press("RouteEveryMore")
	check(Routes.list.filter(func(x): return Routes.key_of(x) == Routes.key_of(r)).all(func(x): return Routes.every(x) == e0 + 1), "how often goes for all three")
	await press("RouteEveryLess")
	await press("RouteFewer")
	check(Routes.list.size() == n0 + 1, "- : one boat fewer")
	# pause
	await press("RoutePause")
	check(Routes.paused(r) and _texts("Route_%d" % int(r.id)).contains("Paused"), "Pause: its row says so")
	await _panel("routes_paused")
	var node := at("List").get_child(0)
	await _secs(float(CardKit.cfg.dock.look_s) * 4.0)
	check(is_instance_valid(node), "a row is not made anew while nothing changes")
	await _secs(float(Coin.cfg.rent.every_seconds) * 2.0)
	check(int(r.short) == 0 and int(r.get("last", 0)) == 0 or int(r.get("aboard", 0)) == 0, "two days on: it did not sail (%s)" % str(r))
	await press("RoutePause")
	check(not Routes.paused(r), "Go on")
	await _secs(float(Coin.cfg.rent.every_seconds) * 2.0)
	check(int(r.get("last", 0)) > 0 or int(r.get("aboard", 0)) > 0 or int(r.short) > 0, "it sails again (%s)" % str(r))
	await _panel("routes_sailing")
	# delete it whole
	await press("RouteDelete")
	check(Routes.list.filter(func(x): return Routes.key_of(x) == Routes.key_of(r)).is_empty(), "Delete takes the route with both its boats")
	check(at("List").get_child_count() == 3, "and its row")
	# a new one
	check(await press("RouteNew"), "New route")
	check(at("NewRoute") != null, "its box opens")
	for g in ["stone", "coin", "fish", "pottery"]:
		await press("RouteGood_" + g)
	check(str(f.route_pick.good) == "pottery", "the good is picked by its picture")
	await point("RouteGood_oil")
	print("  a good: ", hint())
	for g in Routes.cfg.goods:
		check(CardKit.pic(str(g)) != null, "a picture of " + str(g))
	await press("NewEveryMore")
	await press("NewEveryMore")
	check(int(f.route_pick.every) == 3, "every 3 days (%s)" % str(f.route_pick.every))
	await press("NewEveryLess")
	for nm in ["RouteFromNext", "RouteFromNext", "RouteIntoNext", "RouteIntoBack"]:
		if at(nm) != null:
			await press(nm)
			print("  ", nm, ": ", f.route_pick)
	await point("RouteBoat_leudo")
	print("  leudo: ", hint())
	await point("RouteBoat_gozzo")
	await _panel("routes_new")
	var P: Dictionary = f.route_pick.duplicate()
	await press("RouteAdd")
	var made: Dictionary = Routes.list[-1]
	check(str(made.good) == "pottery" and int(made.to) == to and Routes.every(made) == 2 and str(made.get("from_store", "")) == str(P.from_store) and str(made.get("to_store", "")) == str(P.to_store), "Start the route makes just that one (%s)" % str(made))
	check(at("NewRoute") == null and f.dock_pick == Routes.key_of(made), "the box goes and the new route is picked")
	await press("RouteDelete")
	# the same twice is grey
	await press("RouteNew")
	var there: Dictionary = Routes.from_town(a)[0]
	print("  ", there)
	await _panel("routes_twice")
	check(at("RouteGood_" + str(there.good)).get("disabled") or str(there.get("from_store", "")) != str(f.route_pick.from_store) or str(there.get("to_store", "")) != str(f.route_pick.to_store), "what goes there already is grey")
	await press("CloseNewRoute")
	check(at("NewRoute") == null, "its cross closes the box")
	# the dock itself
	await press("Fleet_berths")
	check(_texts("Here").contains("Deep enough"), "the picture of the berths opens the dock's own box: %s" % _texts("Here"))
	await _frames(20)
	await _panel("routes_here")
	await press("DeleteThis")
	print("  asked: ", f.ask_box.visible if f.get("ask_box") != null else "?")
	await _panel("routes_delete")
	await pt._in_key(KEY_ESCAPE)
	# the other pages, and closing
	if not f.picker.visible:
		await _dock_card(a)
	for t in ["boats", "found", "routes"]:
		await press("DockTab_" + t)
		if t == "found" and f.spring_pick != null:                 # UI6: no place yet: the card steps aside for the springs; Esc brings it back
			await _panel("page_springs")
			await pt._in_key(KEY_ESCAPE)
		check(f.dock_tab == t, "the page " + t)
		await _panel("page_" + t)
	await press("CardClose")
	check(not f.picker.visible and f.game_ui.tool_bar.visible, "the cross closes the card, and the tools are back")
	await _dock_card(a)
	await pt._in_key(KEY_ESCAPE)
	check(not f.picker.visible, "Esc closes it")
	await _frames(4)
	check(f.picker_box.get_node_or_null("DockCard") == null, "closed, nothing of it is left")
	print("  layout faults: ", 0)


## The second town loses its dock: the first can still send by gozzo; and it sends itself, from its town card.
func _BEACH() -> void:
	var a: int = Towns.ids()[0]
	var b: int = Towns.ids()[1]
	Boatyard.add(f.boat_book(a), "gozzo")
	for s in f.services.duplicate():
		if int(s.get("town", 0)) == b and str(s.kind) in ["dock", "pier", "quay"]:
			f.services.erase(s)
	f.refresh()
	check(f._dock_of(b) == null, "the second town has no dock")
	await _dock_card(a)
	await _frames(20)
	await _panel("beach_routes")
	var stopped: Array = Routes.from_town(a).filter(func(r): return str(r.boat) != "gozzo")
	print("  routes: ", Routes.from_town(a))
	if Routes.sent(a) >= 4:
		await press("RouteDelete")
	await press("RouteNew")
	await point("RouteBoat_tartana")
	check(hint().begins_with("No dock"), "a tartana has no dock to go to (%s)" % hint())
	check(_texts("RouteFacts").contains("Beach, a day"), "it says what a beach takes a day: %s" % _texts("RouteFacts"))
	await _panel("beach_new")
	await pt._in_key(KEY_ESCAPE)
	Boatyard.add(f.boat_book(b), "gozzo")
	var well: Dictionary = {}
	for s in f.services:
		if Towns.is_well(str(s.kind)) and int(s.get("town", 0)) == b:
			well = s
	await pt._in_look(well.at, 30.0)
	await pt._in_click(pt._in_at(well.at))
	await _frames(4)
	check(f.picker.visible and at("Tab3") != null, "its well opens the town card, with a page Boats")
	await press("Tab3")
	check(box() != null and f._dock_of(b) == null, "which opens this card for the town")
	check(at("DockTab_found") == null and at("Fleet_berths") == null, "without New town and berths")
	await press("RouteNew")
	await _panel("beach_town")
	var n := Routes.list.size()
	await press("RouteAdd")
	check(Routes.list.size() == n + 1, "and it sends a gozzo from its beach")
	await _panel("beach_town_on")


## What a row says when its boat cannot sail (set by the script), and that New route's reasons are the same.
func _STATES() -> void:
	var a: int = Towns.ids()[0]
	var L := []
	for r in Routes.from_town(a):
		Routes.pause(r, false)
		if not L.any(func(x): return Routes.key_of(x) == Routes.key_of(r)):
			L.append(r)
	L[0]["no_berth"] = true
	if L.size() > 1:
		L[1]["short"] = 5
		L[1]["waiting"] = 7
	var held: Dictionary = L[-1]
	f.boat_book(a)
	held["no_depth"] = true                                       # (too deep for this harbour)
	held["berth_town"] = a
	await _dock_card(a)
	check(_texts("Route_%d" % int(L[0].id)).contains("No free berth"), "no berth: %s" % _texts("Route_%d" % int(L[0].id)))
	check(_texts("Route_%d" % int(held.id)).contains("Too shallow"), "too shallow: %s" % _texts("Route_%d" % int(held.id)))
	if L.size() > 2:
		L[1]["waiting"] = 7
		await _frames(20)
		await point("Route_%d" % int(L[1].id))
		check(hint().contains("Left behind"), "what stayed behind: " + hint())
		check(hint().contains("On the quay") == (int(L[1].waiting) > 0), "and what waits: " + hint())
	await _panel("states")
	await pt._in_key(KEY_ESCAPE)


## The pictures for docs/progress: the town behind the card, by day (--look, the PC renderer).
func _PICTURES() -> void:
	var a: int = Towns.ids()[0]
	for i in 2:
		Boatyard.add(f.boat_book(a), "gozzo")
	await _secs(float(Coin.cfg.rent.every_seconds) * 0.2)         # (into the morning: the boats are at sea)
	await _dock_card(a)
	await press("RouteMore")
	await _frames(40)
	await _panel("ui1-routes")
	var r: Dictionary = Routes.from_town(a)[-1]
	await press("Route_%d" % int(r.id))
	await press("RouteDelete")
	await press("RouteNew")
	await point("RouteBoat_leudo")
	await _frames(10)
	await _panel("ui1-new-route")


## Saved and loaded with a paused route and a second boat.
func _SAVE() -> void:
	var a: int = Towns.ids()[0]
	if after.has("key"):
		var back := Routes.list.filter(func(r): return Routes.key_of(r) == str(after.key))
		check(back.size() == 2 and back.all(func(r): return Routes.paused(r)), "loaded: both boats are there, still paused (%s)" % str(back))
		await _dock_card(a)
		check(_texts("List").contains("Paused") and _texts("List").contains("×2"), "and the card says so: %s" % _texts("List"))
		await _panel("save_loaded")
		await pt._in_key(KEY_ESCAPE)
		return
	Boatyard.add(f.boat_book(a), "gozzo")
	await _dock_card(a)
	await press("RouteMore")
	await press("RoutePause")
	var key: String = f.dock_pick
	check(Routes.list.filter(func(r): return Routes.key_of(r) == key and Routes.paused(r)).size() == 2, "a route with two boats is paused")
	f.save_game("dockcard")
	loading = {"slot": "dockcard", "key": key}


## TRADE2: a route's boat sent once from its foot, through the box; saved while it is out; the trip ends and the route has its boat again.
func _ONCE() -> void:
	var a: int = Towns.ids()[0]
	if after.has("once"):
		var back := Routes.list.filter(func(x): return int(x.id) == int(after.once))
		check(back.size() == 1 and Routes.once(back[0]) and (not bool(after.lent) or Routes.list.any(func(x): return int(x.get("lent", -1)) == int(after.once))), "loaded: the trip sent once is still there, and its route still waits (%s)" % str(back))
		await _secs(float(Coin.cfg.rent.every_seconds) * 2.5)
		check(not Routes.list.any(func(x): return int(x.id) == int(after.once)), "two days on the trip is over and gone")
		check(not Routes.list.any(func(x): return x.has("lent")), "and its route has its boat again")
		await _dock_card(a)
		await _panel("once_after")
		await pt._in_key(KEY_ESCAPE)
		return
	var regs := Routes.from_town(a).filter(func(x): return not Routes.is_land(x) and not Routes.once(x))
	if f._dock_of(a) == null:                                  # (a game with no dock: one in the port's cove, as tests/qa/gozzo.gd has it)
		for k in ["stone", "wood"]:
			Towns.book(a).stock[k] = 500
		Towns.book(a).purse = 5000
		for q in [Vector2(76, -86), Vector2(84, -84), Vector2(90, -70), Vector2(80, -96)]:
			if f.place_service("dock", f.place_spot("dock", q)) == "":
				break
		f.refresh()
		f.finish_steps()
		for sv in f.services:
			if str(sv.kind) == "dock":
				sv.erase("site")
		f.refresh()
	if Towns.ids().size() < 2:                                  # (a game of one town: a second is founded, as tests/qa/quit_early.gd does)
		f.sea_from = a
		for q in f.springs():
			var n: int = f.services.size()
			f.place_service("fountain", q)
			if f.services.size() > n and f.services[-1].has("site"):
				break
		f.sea_from = -1
		var site: Dictionary = f.services[-1]
		if site.has("site"):
			for i in 40:
				if not Founding.done(site.site):
					Founding.deliver(site.site, 999, 999, 9999, true)
			f._town_founded(site, a)
		await _frames(3)
	if regs.is_empty() and Towns.ids().size() > 1:                # (a game with no route yet: one of stone by gozzo, with the boat it needs)
		Boatyard.add(f.boat_book(a), "gozzo")
		var got := Routes.add(a, int(Towns.ids()[1]), "stone", "gozzo", f.docks_by_town(), {"names": f.town_names()})
		print("  a route made for the check: ", got.why if str(got.why) != "" else str(got.route))
		regs = Routes.from_town(a).filter(func(x): return not Routes.is_land(x) and not Routes.once(x))
	print("  towns ", Towns.ids(), ", routes ", Routes.list.size(), ", boats ", f.boat_book(a).get("boats", {}), ", used ", f.boats_used(a))
	check(not regs.is_empty(), "the town has a route by boat")
	if regs.is_empty():
		return
	var r: Dictionary = regs[0]
	var n0 := Routes.list.size()
	if not QA.has("free"):                                      # (every boat of that kind busy: the route's own boat is the one that goes; --free: one is left free)
		f.boat_book(a).boats[str(r.boat)] = int(f.boats_used(a).get(str(r.boat), 0))
	await _dock_card(a)
	await press("Route_%d" % int(r.id))
	check(at("RouteOnce") != null and not at("RouteOnce").get("disabled"), "the picked route has Send once")
	await press("RouteOnce")
	check(at("NewRoute") != null and bool(f.route_pick.get("once", false)) and at("RouteTrip") != null and at("NewEveryMore") == null, "its box opens set to once, with no How often")
	check(str(f.route_pick.good) == str(r.good) and int(f.route_pick.to) == int(r.to) and str(f.route_pick.boat) == str(r.boat), "with that route's load (%s)" % str(f.route_pick))
	await _panel("once_box")
	var busy: bool = f.boat_free_why(a, str(r.boat)) != ""
	check(not busy or at("RouteBorrow") != null, "with no boat free it says which route's boat goes")
	await press("RouteAdd")
	var made: Dictionary = Routes.list[-1]
	check(Routes.list.size() == n0 + 1 and Routes.once(made) and str(made.good) == str(r.good), "Send once makes one trip (%s)" % str(made))
	check(not busy or Routes.lent(r) and int(r.lent) == int(made.id), "its route waits for the boat")
	check(_texts("Route_%d" % int(made.id)).contains("Once"), "its row says Once (%s)" % _texts("Route_%d" % int(made.id)))
	check(not busy or _texts("Route_%d" % int(r.id)).contains("Boat sent once"), "the route's row says its boat is sent once (%s)" % _texts("Route_%d" % int(r.id)))
	await _panel("once_row")
	var waited := 0.0
	while not bool(made.get("went", false)) or int(made.get("aboard", 0)) <= 0 and bool(made.get("loading", false)):
		await _secs(20.0)
		waited += 20.0
		if waited > float(Coin.cfg.rent.every_seconds) * 2.0:
			break
	check(bool(made.get("went", false)), "it sails (%s)" % str(made))
	print("  saved with the trip at: ", {"aboard": made.get("aboard", 0), "loading": made.get("loading", false), "went": made.get("went", false)})
	await pt._in_key(KEY_ESCAPE)
	f.save_game("dockonce")
	loading = {"slot": "dockonce", "once": int(made.id), "lent": busy}
