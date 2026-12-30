extends "res://tests/qa/dock_boats.gd"
## UI6 (28 Dec 2026): the New town page of the dock card and choosing a spring in the world, with real clicks: every state of the three approved pictures (docs/mockups/new-cards/new-town-*.png), a mixed
## fleet from the first click to the new town, saved and loaded while it loads and while it is at sea, too few boats and the three ways out, a boat called off, a site that is pulled down.
##   godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/dock_found.gd
## --out=<dir>: pictures; --look: with the town behind it; --parts=SPRINGS,...

const GOODS := ["stone", "coin", "food", "wood"]


func title() -> String:
	return "New town page"


func parts() -> Array:
	return ["HOME", "SPRINGS", "FEW", "OFF", "FLEET", "THIRD"]


func new_page() -> DockFound:
	return box().page as DockFound if box() != null and box().page is DockFound else null


func pick_() -> SpringPick:
	return f.spring_pick


## A real click on something of the picking bar or on a sign.
func tap(nm: String) -> bool:
	var c := pick_().find_child(nm, true, false) as Control if pick_() != null else null
	var was := Vector2.INF
	while c != null and c.is_inside_tree() and c.global_position != was:   # (the camera glides there: wait till it stands still)
		was = c.global_position
		await _frames(8)
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return false
	await pt._in_click(c.get_global_rect().get_center())
	await _frames(4)
	return true


func ready_town(a: int) -> void:
	Chart.see("gorgona")
	var b := Towns.book(a)
	b.stock["stone"] = 120
	b.stock["wood"] = 60
	b.purse = 700
	var B: Dictionary = f.boat_book(a).boats
	B.merge({"gozzo": int(f.boats_used(a).get("gozzo", 0)), "tartana": int(f.boats_used(a).get("tartana", 0)), "leudo": int(f.boats_used(a).get("leudo", 0))}, true)


## Families with no job, for the test (houses that fish become plain homes).
func spare(a: int, n: int) -> void:
	for h in f.plots.houses:
		if FoundFleet.families(f, a) >= n:
			break
		if h.kind != "annex" and str(h.get("use", "home")) != "home" and int(h.get("town", 0)) == a:
			h.use = "home"
			f.refresh(false)
	check(FoundFleet.families(f, a) >= n, "%d families are free to go (%d)" % [n, FoundFleet.families(f, a)])


func _to_page(a: int, isle := "gorgona") -> void:
	await _dock_card(a)
	await press("DockTab_found")
	if pick_() == null:
		return
	if pick_().isle != isle:
		check(await tap("Isle_" + isle), "the island %s in the bar" % isle)
	for i in pick_().spots.size():
		if str(pick_().spots[i].isle) == isle and int(pick_().spots[i].site) < 0:
			await _frames(4)
			check(await tap("Spring_%d" % i), "a click on the sign of %s" % pick_().spots[i].name if pick_() != null else "")
			break
	check(new_page() != null and not (f.fleet_plan as Dictionary).is_empty(), "the card is back with the place")


func set_take(want: Dictionary) -> void:
	for g in want:
		for i in 60:
			var now := int(f.fleet_plan.settlers) if g == "settlers" else int(f.fleet_plan.take[g])
			if now == int(want[g]) or not await press(("Less_" if now > int(want[g]) else "More_") + str(g)):
				break
		var is_ := int(f.fleet_plan.settlers) if g == "settlers" else int(f.fleet_plan.take[g])
		check(is_ == int(want[g]), "%s: %d taken, %d wanted" % [g, is_, int(want[g])])


func says() -> String:
	return "%s | %s" % [_texts("List").replace("\n", " "), _texts("FoundArea").replace("\n", " ")]


func _SPRINGS() -> void:
	var a: int = Towns.ids()[0]
	ready_town(a)
	Chart.seen.erase("palmaria")
	Chart.version += 1
	await _dock_card(a)
	await press("DockTab_found")
	check(pick_() != null and not f.picker.visible and f.tool == "spring", "New town with no place yet: the card steps aside, the springs have their signs")
	if pick_() == null:
		return
	await _frames(6)
	print("  the bar: ", " ".join(pick_()._bar.find_children("*", "Label", true, false).map(func(l): return l.text)))
	print("  the springs: ", pick_().spots.map(func(s): return "%s %s %s" % [s.isle, s.name, s.need]))
	await _panel("springs_home")
	check(pick_().spots.all(func(s): return int(s.need.coin) == int(Founding.cfg().coin) and int(s.need.stone) == int(Founding.cfg().stone) + int(Founding.store().stone) + int(f.level_cost(s.at)) and int(s.need.wood) == int(Founding.store().wood)), "each sign says the game's own numbers")
	check(await tap("Isle_gorgona") and pick_().isle == "gorgona", "a click on an island of the bar")
	await _frames(150)
	check(f.isle_name_at(Vector2(m.cam.target.x, m.cam.target.z)) == "gorgona", "the camera goes there")
	await _frames(150)
	await _panel("springs_gorgona")
	# Esc: back to the card, no place: the gold button
	await pt._in_key(KEY_ESCAPE)
	check(pick_() == null and box() != null and at("ChooseSpring") != null, "Esc: back to the card, with Choose a spring")
	await _panel("no_place")
	await press("ChooseSpring")
	check(pick_() != null, "Choose a spring: there again")
	check(await tap("CloseSprings") and pick_() == null and box() != null, "the cross: back as well")
	await press("ChooseSpring")
	# the unknown island: the Boats page
	check(await tap("Isle_palmaria"), "the island with ?")
	check(f.dock_tab == "boats" and f.dock_isle == "palmaria" and pick_() == null, "an island nobody has been to opens the Boats page there (%s %s)" % [f.dock_tab, f.dock_isle])
	await pt._in_key(KEY_ESCAPE)
	# a click on the ground by the spring
	await _dock_card(a)
	await press("DockTab_found")
	await tap("Isle_gorgona")
	await _frames(150)
	var s: Dictionary = pick_().spots.filter(func(q): return str(q.isle) == "gorgona" and int(q.site) < 0)[0]
	await pt._in_click(pt._in_at((s.at as Vector2) + Vector2(4.0, 3.0)))
	await _frames(4)
	check(new_page() != null and (f.fleet_plan.site as Vector2) == (s.at as Vector2) and _texts("FoundName") == str(s.name), "a click on the ground by the spring picks it: %s" % _texts("FoundName"))
	print("  ", says())
	await _panel("placed")
	check(int(f.fleet_plan.take.stone) == int(s.need.stone) and int(f.fleet_plan.take.wood) == int(s.need.wood) and int(f.fleet_plan.take.coin) == int(s.need.coin), "what the site needs is filled in")
	await press("ChangePlace")
	check(pick_() != null and pick_().isle == "gorgona", "Change place: there again")
	await tap("Isle_capraia")
	for i in pick_().spots.size():
		if str(pick_().spots[i].isle) == "capraia":
			await _frames(3)
			await tap("Spring_%d" % i)
			break
	check(new_page() != null and str(f.fleet_plan.isle) == "capraia", "another place, on the town's own island: %s" % [f.fleet_plan])
	await _panel("placed_home")
	# the old way in: Build, Well, on a spring across the sea
	await pt._in_key(KEY_ESCAPE)
	f.fleet_plan = {}
	var n0: int = f.services.size()
	await _build_on("fountain", s.at)
	check(f.services.size() == n0 and new_page() != null and (f.fleet_plan.site as Vector2) == (s.at as Vector2), "Build, Well, a spring across the sea: the page opens with it")
	await pt._in_key(KEY_ESCAPE)
	f.fleet_plan = {}


## Three gozzi are wanted and one is free, as in new-town-too-few-boats.png.
func _FEW() -> void:
	var a: int = Towns.ids()[0]
	ready_town(a)
	spare(a, 5)
	Boatyard.add(f.boat_book(a), "gozzo")
	await _to_page(a)
	await set_take({"settlers": 3, "food": 12, "wood": 12})
	print("  ", says())
	await _panel("few")
	check(at("SetSail").disabled and _texts("Ways").contains("2 gozzi short"), "one gozzo for three families: %s" % _texts("Ways"))
	await point("SetSail")
	check(hint() == "Too few boats", "Set sail is grey and says: %s" % hint())
	await point("OrderMissing")
	print("  order: %s '%s'" % [_texts("OrderMissing"), hint()])
	# no boatyard: grey
	var yards: Array = f.services.filter(func(s): return str(s.kind) == "boatyard" and int(s.get("town", 0)) == a)
	for y in yards:
		f.services.erase(y)
	await _frames(40)
	await point("OrderMissing")
	check(at("OrderMissing").disabled and hint() == "No boatyard", "with no boatyard it cannot be ordered: %s" % hint())
	await _panel("few_no_yard")
	f.services.append_array(yards)
	spare(a, 6)
	await _frames(40)
	var o0 := Boatyard.orders(f.boat_book(a)).size()
	if not at("OrderMissing").disabled:
		await press("OrderMissing")
		check(Boatyard.orders(f.boat_book(a)).size() == o0 + 2, "Order 2: two gozzi are on order")
		check(at("OrderMissing") == null and at("Coming") != null, "and the page says when they are ready: %s" % _texts("Ways"))
	else:
		await point("OrderMissing")
		check(false, "ordering: %s" % hint())
	await _panel("few_ordered")
	# free a busy one: of a route (it sails home first), and one of the fishing families'
	await press("FreeBusy")
	check(at("Busy") != null, "Free a busy boat opens the list")
	print("  busy: ", _texts("Busy"))
	await _panel("few_busy")
	var r: Dictionary = new_page()._busy().filter(func(x): return x.job == "route")[0]
	var n0 := Routes.list.size()
	await press("Free_" + str(r.key).validate_node_name())
	check(Routes.list.size() == n0 - 1, "a boat is taken off its route")
	var fish: Array = new_page()._busy().filter(func(x): return x.job == "fish" and x.pic == "gozzo")
	var use0 := int(new_page()._O.use.gozzo)
	for i in 2:
		if not fish.is_empty():
			await press("Free_" + str(fish[0].key).validate_node_name())
	print("  ", _texts("Ways"), " fishing ", f.fleet_plan.fishing, " free ", new_page()._O.use)
	check(int(f.fleet_plan.fishing.get("gozzo", 0)) == 2 and (int(new_page()._O.use.gozzo) == use0 + 2 or at("Coming") != null or new_page()._O.fits), "two of the fishing boats are spoken for")
	await _panel("few_freed")
	await press("CloseBusy")
	check(at("Busy") == null, "its cross closes the list")
	f.fleet_plan.fishing = {}
	# send what fits: stone, coin and one family now, the rest stays in the plan
	Boatyard.orders(f.boat_book(a)).clear()
	var B: Dictionary = f.boat_book(a).boats
	B["gozzo"] = int(f.boats_used(a).get("gozzo", 0)) + 1
	B["tartana"] = int(f.boats_used(a).get("tartana", 0))
	B["leudo"] = int(f.boats_used(a).get("leudo", 0))
	await _frames(40)
	var stock0 := int(Towns.book(a).stock.stone)
	var purse0 := int(Towns.book(a).purse)
	var noted0 := _noted(a)
	var need: int = f.fleet_plan.need.stone
	print("  what fits: ", _texts("SendFits"))
	check(_texts("SendFits").contains("1 family") and _texts("SendFits").contains("50 coin"), "Send what fits says what goes")
	await press("SendFits")
	check(Voyages.list.size() == 1 and int(Voyages.list[0].cargo.stone) == mini(need, 12) and int(Voyages.list[0].settlers) == 1, "one gozzo goes: %s" % [Voyages.list.map(func(v): return [v.boat, v.cargo, v.settlers])])
	print("  paid: stone %d -> %d, coin %d -> %d; meanwhile the town: %s" % [stock0, int(Towns.book(a).stock.stone), purse0, int(Towns.book(a).purse), _since(noted0, _noted(a))])
	check(int(Towns.book(a).stock.stone) == stock0 - int(Voyages.list[0].cargo.stone) - _used(_since(noted0, _noted(a))) and int(Towns.book(a).purse) == purse0 - Voyages.coin_needed(Voyages.list[0].cargo), "and it is paid for once")
	check(new_page() != null and int(f.fleet_plan.settlers) == 2 and int(f.fleet_plan.take.coin) == 0, "the rest stays in the plan: %s %d" % [f.fleet_plan.get("take", {}), int(f.fleet_plan.get("settlers", 0))])
	print("  ", says())
	await _panel("few_rest")
	await pt._in_key(KEY_ESCAPE)
	# the site's own card offers more boats
	var site = f.town_sites().values()[0]
	f._fill_service_popup(site)
	await _frames(3)
	var wants: bool = not f.site_wants_left(int(site.town)).is_empty()
	check((at("SendBoat") != null) == wants, "the site's card has Send boats when it still wants something (%s)" % wants)
	if at("SendBoat") != null:
		await press("SendBoat")
		check(new_page() != null and (f.fleet_plan.site as Vector2) == (site.at as Vector2), "and it opens the page with that site")
	await pt._in_key(KEY_ESCAPE)


## A boat freed from its route while it is at sea sails home first: it cannot be sent yet, and the page says when it can.
func _HOME() -> void:
	var a: int = Towns.ids()[0]
	ready_town(a)
	spare(a, 3)
	var out_ := {}
	for i in 200:
		for r in DockFacts.boats(f, a):
			if r.job == "route" and r.boats.any(func(b): return b.where != "home"):
				out_ = r
		if not out_.is_empty():
			break
		await _secs(3.0)
	check(not out_.is_empty(), "a boat of a route is at sea: %s" % said(out_) if not out_.is_empty() else "a boat of a route is at sea")
	await _secs(4.0)
	for i in 2:                                                # (START1: with the wood the load is 52 spaces, three gozzi: two are free, the third comes home)
		Boatyard.add(f.boat_book(a), "gozzo")
	await _to_page(a)
	await set_take({"settlers": 1, "food": 0})
	var use0 := int(new_page()._O.use.gozzo)
	await press("FreeBusy")
	await press("Free_" + str(out_.key).validate_node_name())
	await _frames(4)
	print("  use ", use0, " -> ", new_page()._O.use, " coming ", new_page()._O.coming, " '", _texts("Ways"), "'")
	check(int(new_page()._O.use.gozzo) == use0 and _texts("Ways").contains("Home"), "freed at sea: not yet to be had, and when it is home")
	await _panel("home")
	for i in 200:
		if int(new_page()._O.use.gozzo) > use0:
			break
		await _secs(3.0)
		await _frames(20)
	check(int(new_page()._O.use.gozzo) == use0 + 1 and at("Enough") != null, "once home it is free, and the page takes it")
	await pt._in_key(KEY_ESCAPE)
	f.fleet_plan = {}


## Called off at the quay, and a site that is pulled down: nothing is lost and nothing is doubled.
func _OFF() -> void:
	var a: int = Towns.ids()[0]
	if Voyages.list.is_empty():
		check(false, "the boat of the last part")
		return
	await _dock_card(a)
	await press("DockTab_boats")
	var v: Dictionary = Voyages.list[0]
	check(Voyages.waits(v), "it is still loading")
	await _secs(6.0)                                            # (some of it is on the road)
	var T: Dictionary = LiveFish.towns[a]
	var stone := func() -> int: return _has(a, "stone")
	var was := int(stone.call())
	var noted0 := _noted(a)
	var purse := int(Towns.book(a).purse)
	var own := int(f.boat_book(a).boats.gozzo)
	await press(row(rows("found")[0]))
	await _panel("off")
	await press("BoatCallOff")
	check(Voyages.list.is_empty() and int(f.boat_book(a).boats.gozzo) == own + 1, "Call off: the boat is the town's again")
	check(int(Towns.book(a).purse) == purse + Voyages.coin_needed(v.cargo), "its coin is back")
	check(LiveFish.balance(T).ok, "every crate is somewhere: %s" % [LiveFish.balance(T)])
	print("  stone before %d, in the boat's load %d, after %d; meanwhile the town: %s" % [was, int(v.cargo.stone), int(stone.call()), _since(noted0, _noted(a))])
	check(int(stone.call()) == was - _used(_since(noted0, _noted(a))), "and its stone lies in the town, once (what waited on the quay counted as the town's before too)")
	await _secs(30.0)
	check(LiveFish.balance(T).ok, "later too: %s" % [LiveFish.balance(T)])
	await pt._in_key(KEY_ESCAPE)
	# another one, and its site is pulled down while it loads: it brings everything home
	Towns.book(a).stock["stone"] = int(Towns.book(a).stock.stone)
	var well = f.town_sites().values()[0]
	Boatyard.add(f.boat_book(a), "tartana")
	var R := FoundFleet.send(f, a, well.at, {"stone": 9, "coin": 50, "food": 6, "wood": 5}, 0, {"gozzo": 1, "tartana": 1})
	check(R.why == "" and Voyages.list.size() == 1, "with room for all in the first the second stays at home (%s, %d)" % [R.why, Voyages.list.size()])
	own = int(f.boat_book(a).boats.tartana)
	f.remove_service(well.at)
	purse = int(Towns.book(a).purse)
	var wait := 0
	while not Voyages.list.is_empty() and wait < 1500:
		await _secs(2.0)
		wait += 2
		purse = purse if not Voyages.list.is_empty() else purse
	print("  after %d s: %s" % [wait, f.note])
	check(Voyages.list.is_empty() and int(f.boat_book(a).boats.tartana) == own + 1, "it found no site and is home")
	check(LiveFish.balance(T).ok, "and its crates lie on the quay: %s" % [LiveFish.balance(T)])
	f.fleet_plan = {}


func aboard() -> Dictionary:
	var out_ := {"settlers": 0}
	for g in GOODS:
		out_[g] = 0
	for v in Voyages.list:
		out_.settlers += int(v.settlers)
		for g in GOODS:
			out_[g] += int(v.cargo.get(g, 0))
	return out_


## The fleet in words that a save does not change (the order in a dictionary, -0).
func whole() -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(Voyages.list.map(func(v): return {"id": int(v.id), "boat": v.boat, "fleet": int(v.fleet), "settlers": int(v.settlers), "cargo": v.cargo, "gone": snappedf(float(v.gone), 0.01) + 0.0, "secs": snappedf(float(v.secs), 0.01), "loading": v.get("loading", {})}))), "", true)


func fleet_says() -> Array:
	return Voyages.list.map(func(v): return "%s %s %d fam, gone %.1f of %.1f%s" % [v.boat, v.cargo, v.settlers, v.gone, v.secs, " LOADING" if v.has("loading") else ""])


## A mixed fleet, as in new-town-ready.png: one tartana and one gozzo for four families.
func _FLEET() -> void:
	var a: int = Towns.ids()[0]
	if after.has("at"):
		print("  loaded: ", fleet_says())
		check(whole() == str(after.list), "loaded %s: the fleet is as it was (%s, before %s)" % [after.at, whole(), after.list])
		check(LiveFish.balance(LiveFish.towns[a]).ok, "and so are the crates")
	if str(after.get("at", "")) == "sea":                      # (while it loads: in _FLEET's first half, with a click)
		await _dock_card(a)
		await press("DockTab_boats")
		check(rows("found").size() == Voyages.list.size(), "the Boats page shows all of it: %s" % [rows("found").map(said)])
		await _panel("fleet_loaded_" + str(after.at))
		await pt._in_key(KEY_ESCAPE)
	var want: Dictionary = after.get("want", {})
	if not after.has("at"):
		ready_town(a)
		spare(a, 5)
		f.fleet_plan = {}
		Boatyard.add(f.boat_book(a), "gozzo")
		Boatyard.add(f.boat_book(a), "tartana")
		await _to_page(a)
		await set_take({"settlers": 4, "food": 24, "wood": 14, "stone": int(f.fleet_plan.need.stone) + 4})
		await _frames(20)
		print("  ", says())
		await _panel("ready")
		check(not at("SetSail").disabled and at("Enough") != null, "enough boats, Set sail is green")
		check(f.fleet_plan.boats.get("tartana", 0) == 1 and f.fleet_plan.boats.get("gozzo", 0) == 1, "it takes one of each by itself: %s" % [f.fleet_plan.boats])
		check(_texts("YouNeed").contains("4") and _texts("YouNeed").contains("or"), "You need: %s" % _texts("YouNeed"))
		# by hand: a boat fewer is too few; the page offers to choose again
		await press("Fewer_gozzo")
		check(at("SetSail").disabled and at("BoatsAuto") != null, "without the gozzo there are too few")
		await _panel("ready_fewer")
		await press("BoatsAuto")
		check(at("Enough") != null, "Pick boats for me")
		await press("Fewer_gozzo")
		await press("Another_gozzo")
		check(at("Enough") != null and int(f.fleet_plan.boats.gozzo) == 1, "or by hand")
		await point("Another_gozzo")
		check(hint() == "No gozzo free", "one more there is not: %s" % hint())
		want = (f.fleet_plan.take as Dictionary).duplicate()
		want["settlers"] = int(f.fleet_plan.settlers)
		want["need"] = (f.fleet_plan.need as Dictionary).duplicate()
		var b := Towns.book(a)
		var was := [int(b.stock.stone), int(b.stock.wood), int(b.purse), FoundFleet.families(f, a)]
		await press("SetSail")
		print("  sent: ", fleet_says(), " ", f.note)
		check(Voyages.list.size() == 2 and Voyages.list.all(func(v): return int(v.fleet) == int(Voyages.list[0].id)), "two boats, one fleet")
		var on := aboard()
		check(GOODS.all(func(g): return int(on[g]) == int(want[g])) and int(on.settlers) == int(want.settlers), "all he chose is aboard: %s" % [on])
		check([int(b.stock.stone), int(b.stock.wood), int(b.purse), FoundFleet.families(f, a)] == [was[0] - int(want.stone), was[1] - int(want.wood), was[2] - int(want.coin) - int(want.food) * int(Voyages.cfg.cargo.food.price), was[3] - int(want.settlers)], "and has left the town once: %s" % [[int(b.stock.stone), int(b.stock.wood), int(b.purse), FoundFleet.families(f, a), was]])
		check(f.dock_tab == "boats" and page().picked().get("job", "") == "found", "the Boats page shows it loading")
		await _panel("fleet_loading")
		await pt._in_key(KEY_ESCAPE)
		await _secs(2.0)
		check(Voyages.list.any(func(v): return v.has("loading")), "still loading")
		f.save_game("dockfound")
		loading = {"slot": "dockfound", "at": "loading", "want": want, "list": whole()}
		return
	if str(after.at) == "loading":
		var wait := 0.0
		var one := false
		while Voyages.list.any(func(v): return v.has("loading")) and wait < 900.0:
			if not one and Voyages.list.any(func(v): return not v.has("loading")):
				one = true
				check(Voyages.list.all(func(v): return float(v.gone) <= 0.0), "one has its load and waits for the other: %s" % [fleet_says()])
			await _secs(1.0)
			wait += 1.0
		print("  loaded after %.0f s: %s; %s" % [wait, f.note, fleet_says()])
		check(wait < 900.0 and str(f.note).contains("2 boats have sailed"), "they sail together: %s" % f.note)
		await _secs(12.0)
		check(float(Voyages.list[0].gone) - float(Voyages.list[1].gone) > 1.0 and is_equal_approx(float(Voyages.list[0].secs), float(Voyages.list[1].secs)), "one after the other, as fast as the slowest: %s" % [fleet_says()])
		await _dock_card(a)
		await press("DockTab_boats")
		print("  ", rows("found").map(said))
		await _panel("fleet_sea")
		await pt._in_key(KEY_ESCAPE)
		f.save_game("dockfound")
		loading = {"slot": "dockfound", "at": "sea", "want": want, "list": whole()}
		return
	var tid: int = f.town_sites().keys()[0]
	var own := {}
	for v in Voyages.list:
		own[v.boat] = int(own.get(v.boat, 0)) + 1
	var secs := 0.0
	while not Voyages.list.is_empty() and secs < 900.0:
		await _secs(0.5)
		secs += 0.5
	var nb := Towns.book(tid)
	print("  %s: purse %d, stock %s, food %d, due %d, moved %d, boats %s; %s" % [nb.name, int(nb.purse), nb.stock, int(nb.food), int(nb.due), int(nb.moved), f.boat_book(tid).boats, f.note])
	check(bool(nb.founded) and not f.town_sites().has(tid), "the town is founded")
	check(int(nb.purse) == int(want.coin) - int(want.need.coin) + int(Founding.cfg().start_purse), "its purse: %d" % int(nb.purse))
	var there := func(g: String) -> int: return int(nb.stock.get(g, 0)) + (int(StockLive.outside(LiveFish.towns[tid]).get(g, 0)) if LiveFish.towns.has(tid) else 0)
	var own_store := Founding.store()                          # (START1: what was brought as its first store is its stock now)
	check(int(there.call("stone")) == int(want.stone) - int(want.need.stone) + int(own_store.stone) and int(there.call("wood")) == int(want.wood) - int(want.need.wood) + int(own_store.wood), "its stone %d and wood %d" % [there.call("stone"), there.call("wood")])
	check(int(nb.food) == int(want.food) and int(nb.due) + int(nb.moved) == int(want.settlers), "its food and families: all that he took")
	check(own.keys().all(func(k): return int(f.boat_book(tid).boats.get(k, 0)) == int(own[k]) + int(Boatyard.cfg.found_with.get(k, 0))), "the boats are the new town's")
	await _panel("fleet_founded")


## With three towns: the second town founds too; what its page says is its own.
func _THIRD() -> void:
	print("  towns: ", Towns.ids().map(func(t): return Towns.book(t).name))
	var b: int = Towns.ids()[1]
	f.fleet_plan = {}
	if f._dock_of(b) == null:
		print("  (the second town has no dock)")
		return
	ready_town(b)
	await _dock_card(b)
	await press("DockTab_found")
	check(pick_() != null and pick_().tid == b, "the second town chooses too")
	await _panel("third_pick")
	if pick_() != null and not pick_()._signs.is_empty():
		await tap("Spring_%d" % int(pick_()._signs.keys()[0]))
	print("  ", says())
	check(new_page() != null and int(f.fleet_plan.town) == b, "its page")
	await _panel("third_page")
	# nothing is worked out while the card is closed
	await pt._in_key(KEY_ESCAPE)
	check(box() == null and pick_() == null, "closed: nothing of it is left")


## The pictures for docs/progress (--look, the PC renderer).
func _PICTURES() -> void:
	var a: int = Towns.ids()[0]
	m.get_viewport().disable_3d = true                          # (the clicks go fast; the world is drawn for each picture only)
	ready_town(a)
	Towns.book(a).stock["stone"] = 40
	Towns.book(a).stock["wood"] = 14
	Towns.book(a).purse = 180
	spare(a, 5)
	Boatyard.add(f.boat_book(a), "gozzo")
	await _dock_card(a)
	await press("DockTab_found")
	await tap("Isle_gorgona")
	m.cam.set_view({"target": m.cam.target, "yaw": 30.0, "pitch": -24.0, "dist": 75.0, "fov": 50.0})
	await _shot("ui6-spring")
	for i in pick_().spots.size():
		if str(pick_().spots[i].isle) == "gorgona":
			pick_().choose(pick_().spots[i])
			break
	await _dock_look(a)
	await set_take({"settlers": 3, "food": 12, "wood": 8})
	await _shot("ui6-few")
	Boatyard.add(f.boat_book(a), "tartana")
	await _frames(30)
	await set_take({"settlers": 4, "food": 24, "wood": 14})
	await _shot("ui6-ready")


## The town behind the card, seen from the side.
func _dock_look(a: int) -> void:
	var d: Vector2 = f._dock_of(a).at
	m.cam.set_view({"target": Vector3(d.x, 2.0, d.y), "yaw": 30.0, "pitch": -28.0, "dist": 90.0, "fov": 50.0})
	await _frames(3)


func _shot(tag: String) -> void:
	await pt._in_move(Vector2(30, 880))
	m.get_viewport().disable_3d = false
	await _frames(6)
	await _panel(tag)
	m.get_viewport().disable_3d = true


## What the town's own day book says of its stone and coin so far: {"stone/kiln": n}.
func _noted(tid: int) -> Dictionary:
	var out := {}
	for g in ["stone", "coin"]:
		var L: Dictionary = (Records._open.get(tid, {}) as Dictionary).get(g, {})
		for k in L:
			out[g + "/" + str(k)] = int(L[k])
	return out


func _since(was: Dictionary, now: Dictionary) -> Dictionary:
	var out := {}
	for k in now:
		if int(now[k]) != int(was.get(k, 0)):
			out[k] = int(now[k]) - int(was.get(k, 0))
	return out


## Stone that the town itself took meanwhile (a house being made bigger takes one when its turn comes).
func _used(since: Dictionary) -> int:
	return int(since.get("stone/homes", 0)) + int(since.get("stone/building", 0)) + int(since.get("stone/kiln", 0))
