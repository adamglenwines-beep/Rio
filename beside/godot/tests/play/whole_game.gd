extends "res://tests/play/play_test.gd"
## The game played by a script: the valley, the first steps on another island, the place and brush tools.


## J2: the first steps of a game on one of the sea's other islands, by script
## (--play --playisland=giannutri): the well on its spring, a lane, plots approved along it,
## families arrive, houses are given trades. Where everything goes: data/play.json ->
## test_islands, in the island's own metres. After --playtest the island's town is a second
## town in the same game, and the script checks the first town's books are left alone.
func _play_island(nm: String) -> void:
	var tag := "Island test (%s): " % nm
	Play.ready()
	var TI: Dictionary = Play.cfg.get("test_islands", {})
	var isle := Island.index_of(str((TI.get(nm, {}) as Dictionary).get("island", nm)) if TI.get(nm) is Dictionary else nm)   # N2: an entry may name its island
	if isle < 0 or not TI.has(nm) or PlotField.land != "island":
		print(tag, "FAIL: no such island in the sea, or no script for it in play.json -> test_islands")
		return
	var T: Dictionary = TI[nm]
	var off: Vector2 = Island.isles[isle].at
	var spot := func(q: Array) -> Vector2: return Vector2(q[0], q[1]) + off
	var second := Play.families() > 0 or game.field.services.size() > 0   # a game is already under way (Capraia's script ran first)
	if not second:
		game.field.new_game()
	var before := {}
	for tid in (Towns.ids() if second else []):
		var bk := Towns.book(tid)
		before[tid] = [Play.families(tid), int(bk.purse), str(bk.stock)]
	var fails := 0
	if second:                                               # for comparison with the same step once there are lanes on two islands
		var tb := Time.get_ticks_msec()
		game.field.refresh()
		print(tag, "(before anything is built here, working the town out again takes %d ms)" % (Time.get_ticks_msec() - tb))
	var t0 := Time.get_ticks_msec()
	# the well on the spring
	var well: Vector2 = spot.call(T.well)
	if second and Coin.cannot_afford("fountain") != "":
		print(tag, "(the script adds %d coin for the well)" % Coin.cost("fountain"))
		Coin.purse += Coin.cost("fountain")
	var from_tid := Towns.active
	var boat_cargo := {}
	var boat_settlers := 0
	if second:                                               # J3: the founding goods go by boat from the first town
		var BT: Dictionary = Play.cfg.get("test_boat", {})
		var dock = null
		for o in game.field.services:
			if str(o.kind) == "dock" and int(o.get("town", 0)) == from_tid:
				dock = o
		if dock == null:                                       # N2: a third town: the town being shown may have no dock, so any town's dock will do
			for o in game.field.services:
				if str(o.kind) == "dock" and not o.has("site") and dock == null:
					dock = o
					from_tid = int(o.get("town", 0))
		if dock == null:
			print(tag, "FAIL: %s has no dock to load a boat at" % str(Towns.book(from_tid).name))
			return
		var fb := Towns.book(from_tid)
		var inm := str(Island.isles[isle].name)
		if not Chart.known(inm):                               # N2: an island not yet charted is reached by an exploring boat first, as in a real game
			var why_x: String = game.field.explore(from_tid, inm, "gozzo")
			if why_x != "":
				print(tag, "an exploring gozzo -> %s (the script adds a gozzo and 40 coin)" % why_x)
				Boatyard.add(fb, "gozzo")
				fb.purse = int(fb.purse) + 40
				why_x = game.field.explore(from_tid, inm, "gozzo")
			if why_x != "":
				print(tag, "FAIL: no boat could be sent to chart %s: %s" % [inm, why_x])
				return
			print(tag, "%s is not yet charted: a gozzo sails from %s to chart it (%d m by its course, %d days out)" % [inm, str(fb.name), int(game.field.explore_metres), int(Chart.trips[-1].out)])
			var gx := 0
			while not Chart.known(inm) and gx < 30:
				game.field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
				gx += 1
			print(tag, "%s after %d days: %s" % [inm, gx, "charted" if Chart.known(inm) else "STILL NOT CHARTED"])
			if not Chart.known(inm):
				print(tag, "FAIL")
				return
		if Boatyard.on and Boatyard.owned(fb, str(BT.boat)) == 0:   # the script's founding boat: a boatyard builds it in a real game
			print(tag, "(the script gives %s a %s; a boatyard builds one in a real game)" % [str(fb.name), str(BT.boat)])
			Boatyard.add(fb, str(BT.boat))
		game.field.boat_plan = {"boat": str(BT.boat), "cargo": (BT.cargo as Dictionary).duplicate(), "settlers": int(BT.settlers)}
		var free: int = game.field.jobless_homes(from_tid).size()
		print(tag, "%s before the boat: %d families (%d with no job), purse %d, stone %d, wood %d" % [str(fb.name), Play.families(from_tid), free, int(fb.purse), int(fb.stock.get("stone", 0)), int(fb.stock.get("wood", 0))])
		game.field.boat_plan.settlers = 99
		print(tag, "asked to take 99 settlers -> ", game.field.load_boat(dock))
		game.field.boat_plan.settlers = int(BT.settlers)
		var need := Voyages.coin_needed(BT.cargo) + Coin.cost("fountain") - int(fb.purse)
		var short_stone := int(BT.cargo.get("stone", 0)) - int(fb.stock.get("stone", 0))
		if need > 0 or short_stone > 0:
			print(tag, "first try -> ", game.field.load_boat(dock) if game.field.load_boat(dock) != "" else "(loads, but the town could not also pay for the well)")
			game.field.boat_load = {}
			print(tag, "(the script adds %d coin and %d stone to %s so the boat can be loaded)" % [maxi(0, need), maxi(0, short_stone), str(fb.name)])
			fb.purse = int(fb.purse) + maxi(0, need)
			fb.stock["stone"] = int(fb.stock.get("stone", 0)) + maxi(0, short_stone)
		print(tag, "a well across the sea with no boat loaded -> ", game.field.place_service("fountain", well))
		var lw: String = game.field.load_boat(dock)
		print(tag, "the boat is loaded at the dock at %s: %s%s" % [dock.at, Voyages.words(str(BT.boat), BT.cargo, int(BT.settlers)), "" if lw == "" else " REFUSED: " + lw])
		if lw != "":
			print(tag, "FAIL")
			return
		boat_cargo = BT.cargo
		boat_settlers = int(BT.settlers)
		for tid0 in before:                                    # what the town has once the script's own additions are in
			before[tid0] = [Play.families(tid0), int(Towns.book(tid0).purse), str(Towns.book(tid0).stock)]
	var why: String = game.field.place_service("fountain", well)
	print(tag, "the well on the spring at %s (the island's own %s), ground %.1f m%s" % [well, T.well, PlotField.height(well.x, well.y), "" if why == "" else " REFUSED: " + why])
	if why != "":
		print(tag, "FAIL")
		return
	var sv: Dictionary = game.field.services[-1]
	var tid: int = int(sv.town)
	if sv.has("site"):                                      # a second town starts as a site; its goods are on the boat (J3)
		if Voyages.list.is_empty():
			print(tag, "FAIL: no boat sailed")
			return
		var v: Dictionary = Voyages.list[0]
		print(tag, "the boat sails from %s to %s off the site, %d m, %d rent day%s" % [v.a, v.b, int(round((v.a as Vector2).distance_to(v.b))), int(v.total), "" if int(v.total) == 1 else "s"])
		if OS.get_cmdline_user_args().has("--boatstop"):       # for pictures: stop with the boat half way
			game.field._play_tick(float(Coin.cfg.rent.every_seconds) * 0.5)
			print(tag, "stopped with the boat at sea (--boatstop)")
			return
		var guard := 0
		while sv.has("site") and guard < 6:
			var mid: Dictionary = Voyages.at(v, 0.5) if not Voyages.list.is_empty() else {}
			if not mid.is_empty():
				print(tag, "  day %d, midday: the boat is at %s, %d%% of the way, sea under it %.1f m" % [guard + 1, mid.at, int(round(float(mid.t) * 100.0)), PlotField.height(mid.at.x, mid.at.y)])
			game.field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
			print(tag, "  end of day %d: %s" % [guard + 1, game.field.note])
			guard += 1
			if sv.has("site") and Voyages.list.is_empty():      # N2: sloping ground wants more stone for the piazza than one scripted boat brings: a second boat, as the game asks
				var w2 := Founding.wants(sv.site)
				var fb2 := Towns.book(from_tid)
				var dock2 = null
				for o in game.field.services:
					if str(o.kind) == "dock" and int(o.get("town", 0)) == from_tid:
						dock2 = o
				var cargo2 := {}
				if int(w2.stone) > 0:
					cargo2["stone"] = int(w2.stone)
				if int(w2.coin) > 0:
					cargo2["coin"] = int(w2.coin)
				fb2.stock["stone"] = maxi(int(fb2.stock.get("stone", 0)), int(w2.stone))
				fb2.purse = maxi(int(fb2.purse), Voyages.coin_needed(cargo2))
				if Boatyard.on and Boatyard.owned(fb2, str(Play.cfg.test_boat.boat)) == 0:   # the first boat stays with the new town
					Boatyard.add(fb2, str(Play.cfg.test_boat.boat))
				game.field.boat_plan = {"boat": str(Play.cfg.test_boat.boat), "cargo": cargo2, "settlers": 0}
				var lw2: String = game.field.load_boat(dock2) if dock2 != null else "no dock"
				if lw2 == "":
					lw2 = game.field.send_boat(sv.at)
				print(tag, "  a second boat is loaded for what the site still wants (%s; the script tops the town's store up)%s" % [Voyages.words(str(Play.cfg.test_boat.boat), cargo2, 0), "" if lw2 == "" else " REFUSED: " + lw2])
				if not Voyages.list.is_empty():
					v = Voyages.list[0]
		if sv.has("site"):
			print(tag, "FAIL: the site was not founded by the boat's load")
			return
		print(tag, "the new town's book after landing: purse %d, stone %d, food for %d family-days, %d settler famil%s to come" % [int(Towns.book(tid).purse), int(Towns.book(tid).stock.get("stone", 0)), int(Towns.book(tid).food), int(Towns.book(tid).due), "y" if int(Towns.book(tid).due) == 1 else "ies"])
	game.field.show_town(tid)
	var say := func(what: String) -> void:
		print(tag, "%s -> %s: %d plots outlined there, %d approved, %d families, room %d" % [what, str(Towns.book(tid).name),
			game.field._usable.filter(func(h): return h.kind != "annex" and Island.which(h.m.x, h.m.y) == isle).size(),
			game.field._usable.filter(func(h): return h.kind != "annex" and Island.which(h.m.x, h.m.y) == isle and Play.is_approved(h)).size(),
			Play.families(tid), int(Play.room_by.get(tid, 0))])
	say.call("the town is founded")
	if Island.which(Towns.book(tid).at.x, Towns.book(tid).at.y) != isle:
		fails += 1
		print(tag, "FAIL: the town's well is not on this island")
	# a lane
	var lane := []
	for q in T.lane:
		lane.append(spot.call(q))
	game.field.plots.add_path(lane, false)
	var t1 := Time.get_ticks_msec()
	game.field.refresh()
	say.call("a lane drawn (the town worked out again in %d ms)" % (Time.get_ticks_msec() - t1))
	# plots approved along both sides of it
	game.field._hover_ok = true
	for i in lane.size() - 1:
		var a: Vector2 = lane[i]
		var b: Vector2 = lane[i + 1]
		var nrm := (b - a).normalized().orthogonal()
		var along := 0.0
		while along < a.distance_to(b):
			for side in [-1.0, 1.0]:
				game.field._hover = a.lerp(b, along / a.distance_to(b)) + nrm * side * float(TI.brush_side)
				game.field._paint(false)
			along += float(TI.brush_step)
	say.call("the brush dragged along both sides of the lane")
	if second:                                               # J3: the first families are the settlers from the founding town
		game.field.refresh(false)
		var moved := int(Towns.book(tid).moved)
		print(tag, "settlers: %d famil%s moved from %s (%d now) to %s (%d now); %d still to come" % [moved, "y" if moved == 1 else "ies", str(Towns.book(from_tid).name), Play.families(from_tid), str(Towns.book(tid).name), Play.families(tid), int(Towns.book(tid).due)])
		if moved != boat_settlers or Play.families(tid) != boat_settlers:
			fails += 1
			print(tag, "FAIL: the first families should be the %d the boat brought" % boat_settlers)
	if int(Play.room_by.get(tid, 0)) <= 0:
		fails += 1
		print(tag, "FAIL: no plot was approved")
	# families arrive
	var came := 0
	for i in int(T.arrive):
		if int(Play.room_by.get(tid, 0)) > 0:
			var hc := Play.home_cost(Play.families(tid))        # G7: a home costs materials; the script does not wait for a quarry
			if Play.home_short(hc, Towns.book(tid).stock) != "":
				for g in hc:
					Towns.book(tid).stock[g] = int(Towns.book(tid).stock.get(g, 0)) + int(hc[g])
			game.field.arrive({tid: 1})
			came += 1
	say.call("%d families arrive (the script gives each home its stone and wood)" % came)
	if Play.families(tid) <= 0:
		fails += 1
		print(tag, "FAIL: no family moved in")
	# houses are given trades
	for tr in T.get("trades", {}):
		for q in T.trades[tr]:
			var at: Vector2 = spot.call(q)
			var th = null
			for h in game.field.plots.houses:
				if h.kind != "annex" and h.get("use", "home") == "home" and int(h.get("town", -1)) == tid and (th == null or (h.m as Vector2).distance_to(at) < (th.m as Vector2).distance_to(at)):
					th = h
			if th == null:
				fails += 1
				print(tag, "FAIL: no plain home for a %s family" % tr)
				continue
			game.field.picked = th.m
			var whyt: String = game.field.choose_function(tr)
			var near: Dictionary = th.get("near", {})
			var dists := PackedStringArray(["sea %d m" % int(round(float(th.get("shore", INF))))])
			for k in near:
				if k in ["woods", "stone", "shellfish", "lemons", "vines", "fibre", "clay", "olives"]:
					dists.append("%s %d m" % [k, int(round(float(near[k])))])
			print(tag, "house at %s made a %s family (%s)%s" % [th.m, tr, ", ".join(dists), "" if whyt == "" else " REFUSED: " + whyt])
			if whyt != "":
				fails += 1
	game.field.close_picker()
	game.field.refresh(false)
	say.call("the trades are at work")
	print(tag, game.field.town_lines(tid).replace("\n", " | "))
	# the towns that were there before: nothing of theirs may have moved
	for old in before:
		var bk := Towns.book(old)
		var gone := boat_settlers if old == from_tid else 0     # J3: only what went on the boat may have left
		var same: bool = (Play.families(old) >= int(before[old][0]) - gone if second else Play.families(old) == int(before[old][0])) and (second or (int(bk.purse) == int(before[old][1]) and str(bk.stock) == str(before[old][2])))
		print(tag, "%s before and after: families %d -> %d (%d sailed), purse %d -> %d, stock %s -> %s" % [str(bk.name), int(before[old][0]), Play.families(old), gone, int(before[old][1]), int(bk.purse), str(before[old][2]), str(bk.stock)])
		if not same:
			fails += 1
	print(tag, "%s in %d ms" % ["PASS" if fails == 0 else "FAIL (%d)" % fails, Time.get_ticks_msec() - t0])


## The game played by script (--play --playtest[=stage]): draws a lane up from the shore,
## approves plots with the brush, lets families arrive, places the services, and prints what
## happened at each step. `stage` stops it early for pictures: lane / approved / arrived.
func _play_test(stage: String) -> void:
	var say := func(what: String) -> void:
		print("Play test: %s -> %d plots outlined, %d approved, %d houses, %d families, %d waiting, room %d; needs met %d%%; approval %d%%; next family in %.0f s" % [what,
			game.field._usable.filter(func(h): return h.kind != "annex").size(), game.field._usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h)).size(),
			game.field.plots.houses.filter(func(h): return h.kind != "annex").size(), Play.families(), Play.waiting, Play.room,
			int(round(float(game.field.hh.get("wealth", 0.0)) * 100.0)), int(game.field.shown_approval().score), Approval.arrival_seconds(Play.families(), float(game.field.shown_approval().score), "slow")])
	var arrive := func(n: int) -> void:
		for i in n:
			if int(Play.room_by.get(Towns.active, 0)) > 0:
				var hc := Play.home_cost(Play.families(Towns.active))   # G7: a home costs materials; the script does not wait for the quarry
				if Play.home_short(hc, Towns.book().stock) != "":
					print("Play test: (the script adds %s for the next home: %s)" % [str(hc), Play.home_short(hc, Towns.book().stock)])
					for g in hc:
						Towns.book().stock[g] = int(Towns.book().stock.get(g, 0)) + int(hc[g])
				game.field.arrive({Towns.active: 1})
	Play.ready()
	game.field.new_game()
	say.call("a new game")
	var T: Dictionary = Play.cfg.test_island if PlotField.land == "island" else Play.cfg.test
	var lane := []
	for q in T.lane:
		lane.append(Vector2(q[0], q[1]))
	var founded := false
	if Towns.on and stage != "lane":                       # the well first: it founds the town (W1)
		var why0: String = game.field.place_service(T.services[0][0], Vector2(T.services[0][1], T.services[0][2]))
		say.call("place the well%s" % ("" if why0 == "" else " REFUSED: " + why0))
		founded = why0 == ""
	game.field.plots.add_path(lane, false)
	game.field.refresh()
	say.call("one lane drawn")
	if stage == "lane":
		return
	arrive.call(3)
	say.call("three families try to arrive with nothing approved")
	game.field._hover_ok = true
	for q in T.brush:
		game.field._hover = Vector2(q[0], q[1])
		game.field._paint(false)
	say.call("the brush dragged along the lower lane")
	if stage == "approved":
		return
	if stage == "clock":                                   # let the game's own clock bring them, for half a minute
		var t0 := Time.get_ticks_msec()
		var seen := -1
		var days := 0
		while Time.get_ticks_msec() - t0 < 36000:
			await game.get_tree().process_frame
			if Coin.rent_days != days:
				days = Coin.rent_days
				print("Play test: clock at %.0f s -> rent day %d brought %d coin, purse %d" % [(Time.get_ticks_msec() - t0) / 1000.0, days, Coin.last_rent, Coin.purse])
			if Play.families() != seen:
				seen = Play.families()
				print("Play test: clock at %.0f s -> %d families" % [(Time.get_ticks_msec() - t0) / 1000.0, seen])
		game.get_tree().quit()
		return
	arrive.call(int(T.arrive_first))
	say.call("%d families arrive" % int(T.arrive_first))
	game.field._hover = Vector2(T.brush[0][0], T.brush[0][1])
	game.field._paint(true)
	say.call("Shift-brush on a plot with a house (nothing should change)")
	for q in T.get("fishing", []):                         # the houses nearest these spots become fishing houses
		var fh = null
		for h in game.field.plots.houses:
			if h.kind != "annex" and (fh == null or (h.m as Vector2).distance_to(Vector2(q[0], q[1])) < (fh.m as Vector2).distance_to(Vector2(q[0], q[1]))):
				fh = h
		if fh != null:
			game.field.picked = fh.m
			var whyf: String = game.field.choose_function("fishing")
			say.call("house at %s, %d m from the sea, made a fishing family%s" % [fh.m, int(round(float(fh.get("shore", INF)))), "" if whyf == "" else " REFUSED: " + whyf])
	for q in T.get("shellfish", []):                       # a shellfish family by the cove's beds (G1)
		var sh = null
		for h in game.field.plots.houses:
			if h.kind != "annex" and h.get("use", "home") == "home" and (sh == null or (h.m as Vector2).distance_to(Vector2(q[0], q[1])) < (sh.m as Vector2).distance_to(Vector2(q[0], q[1]))):
				sh = h
		if sh != null:
			game.field.picked = sh.m
			var whys: String = game.field.choose_function("shellfish")
			say.call("house at %s made a shellfish family (sea %d m, shellfish beds %d m)%s" % [sh.m, int(round(float(sh.get("shore", INF)))), int(sh.get("near", {}).get("shellfish", -1)), "" if whys == "" else " REFUSED: " + whys])
	for tr in T.get("trades", {}):                         # woodcutter and quarry (A1): the plain home nearest each spot
		for q in T.trades[tr]:
			var th = null
			for h in game.field.plots.houses:
				if h.kind != "annex" and h.get("use", "home") == "home" and (th == null or (h.m as Vector2).distance_to(Vector2(q[0], q[1])) < (th.m as Vector2).distance_to(Vector2(q[0], q[1]))):
					th = h
			if th != null:
				game.field.picked = th.m
				var whyt: String = game.field.choose_function(tr)
				say.call("house at %s made a %s family (woods %d m, stone %d m)%s" % [th.m, tr, int(th.get("near", {}).get("woods", -1)), int(th.get("near", {}).get("stone", -1)), "" if whyt == "" else " REFUSED: " + whyt])
	game.field.close_picker()
	if stage == "fishing":
		return
	for s in T.services:
		if founded and s == T.services[0]:
			continue
		if Coin.cannot_afford(s[0]) != "":                     # the script does not wait for rent days
			print("Play test: (the script adds %s for the %s)" % [Coin.price(s[0]), s[0]])
			Coin.purse += Coin.cost(s[0])
			Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone(s[0])
		var why: String = game.field.place_service(s[0], Vector2(s[1], s[2]))
		if why != "" and PlotField.whole_building(s[0]):       # the script looks round for the nearest spot that will do (F4)
			for ring in range(1, 16):
				for k8 in 12:
					if why != "":
						why = game.field.place_service(s[0], Vector2(s[1], s[2]) + Vector2.from_angle(TAU * k8 / 12.0) * 4.0 * ring)
		say.call("place %s%s%s" % [s[0], "" if why == "" else " REFUSED: " + why, "" if why != "" else " at %s" % [game.field.services[-1].at]])
	for hp in T.get("harbour", []) + T.get("buildings", []):   # a dock and a dockhouse at the cove, and the piazza-scene buildings (B1)
		if Coin.cannot_afford(hp[0]) != "":
			print("Play test: (the script adds %s for the %s)" % [Coin.price(hp[0]), hp[0]])
			Coin.purse += Coin.cost(hp[0])
			Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone(hp[0])
		var whyh: String = game.field.place_service(hp[0], Vector2(hp[1], hp[2]))
		if whyh != "" and Households.cfg.services[hp[0]].has("building"):   # the script looks round for the nearest spot that will do
			for ring in range(1, 14):
				for k8 in 12:
					if whyh != "":
						whyh = game.field.place_service(hp[0], Vector2(hp[1], hp[2]) + Vector2.from_angle(TAU * k8 / 12.0) * 5.0 * ring)
		var got = game.field.services[-1] if whyh == "" else {}
		say.call("place %s%s%s" % [hp[0], "" if whyh == "" else " REFUSED: " + whyh, "" if whyh != "" else " at %s facing %s, ground %.1f" % [got.at, got.get("dir", "-"), float(got.get("y", 0.0))]])
	game.field.refresh(false)
	if stage == "arrived":
		return
	arrive.call(int(T.arrive_more))
	say.call("%d more families arrive" % int(T.arrive_more))
	print("Play test: ", game.field.fish_lines().strip_edges().replace("\n", " | "))
	print("Play test: ", game.field.other_food_lines().replace("\n", " | "))
	var both := 0                                          # G1: families that had both foods today
	for fk in game.field.trade.get("had", {}).get("fish", {}):
		if game.field.trade.had.get("shellfish", {}).has(fk):
			both += 1
	print("Play test: families fed %d; with fish %d, with shellfish %d, with both %d" % [game.field.trade.fed.size(), game.field.trade.get("had", {}).get("fish", {}).size(), game.field.trade.get("had", {}).get("shellfish", {}).size(), both])
	print("Play test: ", game.field.other_goods_lines().replace("\n", " | "))
	print("Play test: ", game.field.wood_lines().replace("\n", " | "))
	Trades.day(game.field.trade)
	print("Play test: after one rent day -> ", game.field.stone_lines().replace("\n", " | "))
	game.field.refresh(false)                                   # G4: the day's fibre is in stock now, so the workshop has work
	print("Play test: the day after -> ", game.field.other_goods_lines().replace("\n", " | "))
	var far = null                                         # a house far up the lane cannot fish
	for h in game.field._usable:
		if h.kind != "annex" and (far == null or float((h.m as Vector2).y) < float((far.m as Vector2).y)):
			far = h
	if far != null:
		print("Play test: the plot furthest inland is %.0f m from the sea -> fishing there: %s" % [game.field.shore_dist(far), "allowed" if Trades.can("fishing", game.field.shore_dist(far)) == "" else Trades.can("fishing", game.field.shore_dist(far))])
	print("Households: %d families; needs %s" % [int(game.field.hh.get("families", 0)), str(game.field.hh.get("needs", {}))])
	if OS.get_cmdline_user_args().has("--levels"):         # G7: homes from carried materials, and houses moving up to level 3
		var lv_line := func(what: String) -> void:
			var st: Dictionary = Towns.book().stock
			print("Levels: %s -> %d families, by level %s; stone %d, wood %d; needs %s" % [what, Play.families(), str(game.field.hh.get("levels", {})), int(st.get("stone", 0)), int(st.get("wood", 0)), str(game.field.hh.get("needs", {}))])
		lv_line.call("as the script left it")
		Towns.book().stock["stone"] = 0
		Towns.book().stock["wood"] = 0
		game.field.refresh(false)
		var before_f := Play.families()
		game.field.arrive({Towns.active: 1})
		print("Levels: a family arrives with no stone or wood in stock -> families %d -> %d; the game says: %s" % [before_f, Play.families(), game.field.arrivals_line().replace("\n", " | ")])
		for d in 3:                                           # three days of quarrying and woodcutting
			Trades.day(game.field.trade_by.get(Towns.active, game.field.trade), Towns.active)
		game.field.refresh(false)
		lv_line.call("after three days of quarry and woodcutter work")
		before_f = Play.families()
		game.field.arrive({Towns.active: 1})
		print("Levels: a family arrives now -> families %d -> %d; jobless families to carry: %d, so the house goes up at %.2f of the plain speed" % [before_f, Play.families(), game.field.jobless_homes(Towns.active).size(), Play.carry_speed(game.field.jobless_homes(Towns.active).size())])
		lv_line.call("its home was paid for from the stock")
		if game.field.upgrade_short.has(Towns.active):
			print("Levels: ", game.field.upgrade_short[Towns.active])
		# The town as the script left it is too thinly supplied for level 3, so the script now plays on as a player would:
		# a church, more families, more makers of each good, then some days.
		if not game.field.services.any(func(s): return str(s.kind).begins_with("church")):
			var tally := {}
			var whyc := "not tried"
			var c0 := Vector2(T.get("church_near", [62, -46])[0], T.get("church_near", [62, -46])[1])
			for ring in range(0, 30):
				for k8 in (1 if ring == 0 else 16):
					if whyc != "":
						if Coin.cannot_afford("church_rustic") != "":
							Coin.purse += Coin.cost("church_rustic")
							Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone("church_rustic")
						whyc = game.field.place_service("church_rustic", c0 + Vector2.from_angle(TAU * k8 / 16.0) * 3.0 * ring)
						if whyc != "":
							tally[whyc] = int(tally.get(whyc, 0)) + 1
			print("Levels: rustic church %s" % ("placed at %s" % [game.field.services[-1].at] if whyc == "" else "REFUSED everywhere within 90 m: " + str(tally)))
			if whyc == "":                                      # and, as a player would, a lane to its door
				var cl: Array = T.get("church_lane_from", [72, -58])
				game.field.plots.add_path([Vector2(cl[0], cl[1]), game.field.services[-1].at as Vector2], false)
				game.field.refresh()
				print("Levels: a lane drawn from the town's lane to the church")
		arrive.call(10)
		game.field.refresh(false)
		lv_line.call("ten more families arrive (the script adds the materials)")
		for job in T.get("level3_jobs", ["fishing", "shellfish", "lemon_grower", "woodcutter", "woodcutter", "fishing", "lemon_grower", "winemaker", "fibre_gatherer", "clothing_workshop", "fishing", "lemon_grower", "fishing", "fishing"]):
			var plain: Array = game.field.plots.houses.filter(func(h): return h.kind != "annex" and h.get("use", "home") == "home")
			if plain.size() <= int(T.get("keep_plain", 8)):
				print("Levels: only %d plain homes left (stalls need sellers and sites need carriers); no more makers" % plain.size())
				break
			var whyj := "no plain home"
			for h in plain:
				if whyj != "":
					game.field.picked = h.m
					whyj = game.field.choose_function(job)
			print("Levels: one more %s family%s" % [job, "" if whyj == "" else " REFUSED: " + whyj])
		game.field.close_picker()
		for d in int(T.get("level3_days", 6)):
			for g in ["stone", "wood"]:                         # the script keeps building materials in stock; goods to eat and wear are the town's own
				Towns.book().stock[g] = maxi(int(Towns.book().stock.get(g, 0)), 24)
			Trades.day(game.field.trade_by.get(Towns.active, game.field.trade), Towns.active)
			game.field.refresh(false)
			game.field.refresh(false)
			lv_line.call("day %d (the script keeps 24 stone and wood in stock)" % (d + 1))
			if game.field.upgrade_short.has(Towns.active):
				print("Levels: ", game.field.upgrade_short[Towns.active])
		print("Levels: ", game.field.other_food_lines().replace("\n", " | "))
		print("Levels: ", game.field.other_goods_lines().replace("\n", " | "))
		var tall := 0
		var ex = null
		for h in game.field.plots.houses:
			if h.kind != "annex" and int(h.get("level", 1)) >= 3:
				tall += 1
				ex = h
		if ex == null:
			for h in game.field.plots.houses:
				if h.kind != "annex" and (ex == null or int(h.get("level", 1)) > int(ex.get("level", 1))):
					ex = h
		print("Levels: houses at level 3: %d (%s)" % [tall, "PASS" if tall > 0 else "FAIL"])
		print("Levels: the pop-up of the highest house: ", game.field.house_lines(ex).replace("\n", " | "))
	if OS.get_cmdline_user_args().has("--trade"):          # J6: a trade post by the dock; a scripted trade buys and sells
		var TR: Dictionary = T.get("trade", {})
		var tid := Towns.active
		var bk := Towns.book(tid)
		Coin.purse += Coin.cost("trade_post")
		Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone("trade_post")
		var whyt: String = game.field.place_service("trade_post", Vector2(0, 0))
		print("Trade: a trade post far from any dock -> %s" % ("PLACED (wrong)" if whyt == "" else whyt))
		var t0 := Vector2(TR.get("near", [80, -66])[0], TR.get("near", [80, -66])[1])
		whyt = "not tried"
		var tally_t := {}
		for ring in range(0, 24):
			for k8 in (1 if ring == 0 else 16):
				if whyt != "":
					whyt = game.field.place_service("trade_post", t0 + Vector2.from_angle(TAU * k8 / 16.0) * 2.5 * ring)
					if whyt != "":
						tally_t[whyt] = int(tally_t.get(whyt, 0)) + 1
		print("Trade: trade post %s" % ("placed at %s, facing the dock" % [game.field.services[-1].at] if whyt == "" else "REFUSED everywhere within 60 m: " + str(tally_t)))
		for job in TR.get("more_makers", []):                   # more makers than the town needs, so there is something to sell
			var whym := "no plain home"
			for h in game.field.plots.houses.filter(func(hh): return hh.kind != "annex" and hh.get("use", "home") == "home"):
				if whym != "":
					game.field.picked = h.m
					whym = game.field.choose_function(str(job))
			print("Trade: one more %s family%s" % [str(job), "" if whym == "" else " REFUSED: " + whym])
		game.field.close_picker()
		Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + int(TR.get("stone", 0))
		print("Trade: the script puts %d stone in the stock, as a quarry town would have" % int(TR.get("stone", 0)))
		var post := TradePost.of(bk)
		for g in TR.get("export", []):
			TradePost.toggle_export(post, str(g))
		for g in TR.get("import", {}):
			TradePost.change_import(post, str(g), int(TR.import[g]))
		print("Trade: set to export %s and to import %s a call" % [str(post.export.keys()), str(post.import)])
		game.field.refresh(false)
		var purse0 := int(bk.purse)
		var stock0: Dictionary = (bk.stock as Dictionary).duplicate()
		var calls := 0
		var sold_any := false
		var bought_any := false
		var trade_days := int(TR.get("days", 4))
		for a in OS.get_cmdline_user_args():                  # --tradedays=3: stop on a day the ship calls, for pictures
			if a.begins_with("--tradedays="):
				trade_days = int(a.trim_prefix("--tradedays="))
		for d in trade_days:
			Trades.day(game.field.trade_by.get(tid, game.field.trade), tid)
			var before := int(bk.purse)
			var said: String = game.field.trade_post_day(tid)
			game.field.refresh(false)
			if said != "":
				calls += 1
				sold_any = sold_any or not (post.last.sold as Dictionary).is_empty()
				bought_any = bought_any or not (post.last.bought as Dictionary).is_empty()
			print("Trade: day %d -> %s Purse %d -> %d; stock %s; waiting at the post %s" % [d + 1, said if said != "" else "no ship today.", before, int(bk.purse), str(bk.stock), str(post.waiting)])
		print("Trade: the post's panel: ", TradePost.lines(bk).replace("\n", " | "))
		print("Trade: purse %d -> %d, stock %s -> %s, %d calls: %s" % [purse0, int(bk.purse), str(stock0), str(bk.stock), calls, "PASS" if whyt == "" and calls > 0 and sold_any and bought_any and int(bk.purse) != purse0 and str(bk.stock) != str(stock0) else "FAIL"])
	if OS.get_cmdline_user_args().has("--townlevel"):      # G8: the town's level, a development point spent, the well's look
		for l in game.field.level_log:
			print("Town level: ", l)
		var tb := Towns.book()
		var wi := Towns.well_of(Towns.active, game.field.services)
		print("Town level: now -> ", Towns.level_lines(tb, game.field.town_counts(Towns.active), game.field.town_kinds(Towns.active)).replace("\n", " | "))
		print("Town level: the well is drawn at look %d of 5 (%s)" % [int(game.field.well_looks.get(wi, 0)), str(Towns.cfg.levels[int(game.field.well_looks.get(wi, 1)) - 1].name)])
		var fish0 := int(game.field.trade_by.get(Towns.active, game.field.trade).get("caught", 0))
		var pts0 := int(tb.points)
		var whyp: String = game.field.take_perk(Towns.active, "good_nets")
		print("Town level: a point spent on Good nets -> %s; points %d -> %d; the fishing catch feeds %d -> %d" % ["taken" if whyp == "" else "REFUSED: " + whyp, pts0, int(tb.points), fish0, int(game.field.trade_by.get(Towns.active, game.field.trade).get("caught", 0))])
		var st0 := Coin.cost_stone("chapel")
		var whys: String = game.field.take_perk(Towns.active, "stonemasons")
		print("Town level: a second perk, Stonemasons -> %s; a chapel's stone %d -> %d" % ["taken" if whys == "" else "refused: " + whys, st0, Coin.cost_stone("chapel")])
		print("Town level: ", "PASS" if game.field.level_log.size() > 0 and whyp == "" and int(game.field.well_looks.get(wi, 0)) == int(tb.level) and int(tb.level) > 1 else "FAIL")
	if OS.get_cmdline_user_args().has("--plotcheck"):      # F3: a store house beside approved plots leaves them alone; on top of them it warns first
		var count := func() -> int: return game.field._usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h)).size()
		Coin.purse += 3 * Coin.cost("store_house")
		var free_plot = null                                  # an approved plot with no house yet
		for h in game.field._usable:
			if h.kind != "annex" and Play.is_approved(h) and not Play.homes.has(Play.plot_id(h)):
				free_plot = h
		if free_plot == null:
			print("Plot check: no approved plot without a house to try")
		else:
			var n0: int = count.call()
			var why_on: String = game.field.place_service("store_house", free_plot.c)
			print("Plot check: a store house on an approved plot -> %s; approved plots %d -> %d (no change wanted)" % ["PLACED WITHOUT WARNING" if why_on == "" else why_on, n0, count.call()])
			var beside := ""
			var spot := Vector2.ZERO
			for ring in range(2, 16):                            # the nearest spot beside it that will do
				for k8 in 16:
					if beside != "ok":
						spot = (free_plot.c as Vector2) + Vector2.from_angle(TAU * k8 / 16.0) * 3.0 * ring
						beside = "ok" if game.field.place_service("store_house", spot) == "" else "no"
			print("Plot check: a store house on free ground %.0f m from that plot -> %s; approved plots %d -> %d (no change wanted)" % [spot.distance_to(free_plot.c), "placed" if beside == "ok" else "no free spot found", n0, count.call()])
			var why_sure: String = game.field.place_service("store_house", free_plot.c, true)
			print("Plot check: the same spot again, agreeing to give the plot up -> %s; approved plots %d -> %d" % ["placed" if why_sure == "" else why_sure, n0, count.call()])
	for a in OS.get_cmdline_user_args():                   # --coindays=8: let the game's own clock run this many days and print the coin curve (F2)
		if a.begins_with("--coindays="):
			var day_s := float(Coin.cfg.rent.every_seconds)
			print("Coin curve: a day is %d s at slow; the plain wait between families %d s; a house takes %d s to build" % [int(day_s), int(Play.cfg.arrivals.seconds), int(Play.cfg.building.seconds)])
			for d in int(a.trim_prefix("--coindays=")):
				var p_before := Coin.purse
				var days_before := Coin.rent_days
				var guard := 0
				while Coin.rent_days == days_before and guard < 400:
					guard += 1
					game.field._play_tick(day_s / 60.0)
				print("Coin curve: day %2d -> %2d families, needs met %3d%%, rent %2d, upkeep %2d, purse %3d -> %3d, stone %d" % [d + 1, Play.families(), int(round(float(game.field.hh.get("wealth", 0.0)) * 100.0)), Coin.last_rent, Coin.last_upkeep, p_before, Coin.purse, int(Trades.stock.get("stone", 0))])
	var site_only := OS.get_cmdline_user_args().has("--town2=site")   # stop while it is still a site, for a picture
	if (OS.get_cmdline_user_args().has("--town2") or site_only) and T.has("town2"):   # founding a second town (T2)
		var T2: Dictionary = T.town2
		var counts := func() -> String:
			var parts := PackedStringArray()
			for tid in Towns.ids(false):
				var bk := Towns.book(tid)
				parts.append("%s: %d families, purse %d, stone %d, goal %d of %d" % [str(bk.name), Play.families(tid), int(bk.purse), int(bk.stock.get("stone", 0)), int(bk.goal) + 1, Coin.goals_of(tid).size()])
			return "; ".join(parts)
		var town1_houses := {}                                # F1: every house of the first town, to check none changes town
		for h in game.field.plots.houses:
			if h.kind != "annex":
				town1_houses[PlotField.house_id(h)] = int(h.get("town", 0))
		print("Town 2: before -> ", counts.call(), "; jobless in the first town: ", game.field.jobless_homes(0).size())
		if Coin.cannot_afford("fountain") != "":
			print("Town 2: (the script adds %d coin for the well)" % Coin.cost("fountain"))
			Coin.purse += Coin.cost("fountain")
		var why2: String = game.field.place_service("fountain", Vector2(T2.well[0], T2.well[1]))
		var site: Dictionary = game.field.services[-1]
		print("Town 2: well placed on the Cala del Ceppo spring%s -> %s" % ["" if why2 == "" else " REFUSED: " + why2, "a construction site" if site.has("site") else "NOT a site"])
		print("Town 2: a day with no lane -> ", game.field.sites_day(), " Site holds ", site.get("site", {}))
		var lane2 := []
		for q in T2.lane:
			lane2.append(Vector2(q[0], q[1]))
		game.field.plots.add_path(lane2, false)
		game.field.refresh()
		print("Town 2: a lane drawn to the site -> joined: ", game.field.site_connected(site))
		var days2 := 0
		while site.has("site") and days2 < (1 if site_only else 12):
			days2 += 1
			var w2 := Founding.wants(site.site)
			if int(Trades.stock.get("stone", 0)) < mini(int(w2.stone), int(Founding.cfg().stone_per_day)) or Coin.purse < mini(int(w2.coin), int(Founding.cfg().coin_per_day)):
				print("Town 2: (the script tops up the old town's stone and coin: it does not wait for the quarry or for rent)")
				Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + int(Founding.cfg().stone_per_day)
				Coin.purse += int(Founding.cfg().coin_per_day)
			print("Town 2: day %d -> %s" % [days2, game.field.sites_day()])
		var nb := Towns.book(int(site.town))
		print("Town 2: founded: %s after %d days with a lane; settlers due %d; food brought %d family-days" % [str(not site.has("site")), days2, int(nb.due), int(nb.food)])
		print("Town 2: after founding -> ", counts.call())
		if site_only:
			game.field.services_changed()
			game.field.picked = site.at
		var run := 0.0 if not site_only else 1e9
		for i in range(lane2.size() - 1, 0, -1):               # the brush along both sides of the lane's end
			var a2: Vector2 = lane2[i]
			var b2: Vector2 = lane2[i - 1]
			var n2 := (b2 - a2).normalized().orthogonal()
			var along := 0.0
			while along < a2.distance_to(b2) and run < float(T2.brush_last):
				for side in [-1.0, 1.0]:
					game.field._hover = a2.lerp(b2, along / a2.distance_to(b2)) + n2 * side * 6.5
					game.field._paint(false)
				along += 4.0
				run += 4.0
		game.field.refresh(false)
		for i in 4:                                           # settlers move as plots have room
			game.field.refresh(false)
		print("Town 2: plots approved round the new well -> ", counts.call(), "; moved ", int(nb.moved), ", still due ", int(nb.due))
		if not site_only:
			game.field.show_town(int(site.town))
			arrive.call(int(T2.arrive))
			game.field.show_town(0)
			arrive.call(2)
		print("Town 2: %d more families arrive there and 2 in the first town -> %s" % [int(T2.arrive), counts.call()])
		var changed := 0                                       # F1: no house of the first town may have changed town
		var still := 0
		for h in game.field.plots.houses:
			if h.kind != "annex" and town1_houses.has(PlotField.house_id(h)):
				still += 1
				if int(h.get("town", 0)) != int(town1_houses[PlotField.house_id(h)]):
					changed += 1
		print("Town 2: of the first town's %d houses before, %d still stand and %d changed town (0 wanted)" % [town1_houses.size(), still, changed])
		var p0 := int(Towns.book(0).purse)
		var p1 := int(nb.purse)
		game.field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)   # one rent day: each town's own rent and upkeep
		print("Town 2: a rent day -> %s: rent %d, upkeep %d, purse %d -> %d; %s: rent %d, upkeep %d, purse %d -> %d" % [str(Towns.book(0).name), int(Towns.book(0).last_rent), int(Towns.book(0).last_upkeep), p0, int(Towns.book(0).purse), str(nb.name), int(nb.last_rent), int(nb.last_upkeep), p1, int(nb.purse)])
		print("Town 2: the new town's own numbers -> ", game.field.town_lines(int(site.town)).replace("\n", " | "))
		print("Town 2: the first town's own numbers -> ", game.field.town_lines(0).replace("\n", " | "))
		if OS.get_cmdline_user_args().has("--routes") and not site_only:   # J4: a boat route carries fish from the first town to the second
			var RT: Dictionary = T.get("routes", {})
			var tid2 := int(site.town)
			var near_place := func(kind: String, c0: Vector2, step: float, want_town: int) -> String:
				var whyp := "not tried"
				for ring in range(0, 30):
					for k8 in (1 if ring == 0 else 16):
						if whyp != "":
							if Coin.cannot_afford(kind) != "":
								Coin.purse += Coin.cost(kind)
								Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + Coin.cost_stone(kind)
							whyp = game.field.place_service(kind, c0 + Vector2.from_angle(TAU * k8 / 16.0) * step * ring)
							if whyp == "" and int(game.field.services[-1].get("town", 0)) != want_town:
								game.field.remove_service(game.field.services[-1].at)
								whyp = "it would belong to the other town"
				return whyp
			game.field.show_town(tid2)
			var why_d: String = near_place.call("dock", site.at as Vector2, 4.0, tid2)
			print("Routes: a dock for %s -> %s" % [str(nb.name), "placed at %s" % [game.field.services[-1].at] if why_d == "" else "REFUSED: " + why_d])
			var why_s: String = near_place.call("fish_stall", (site.at as Vector2) + Vector2(4.5, 0), 1.5, tid2)
			print("Routes: a fish stall on its piazza -> %s" % ("placed" if why_s == "" else "REFUSED: " + why_s))
			game.field.show_town(0)
			for job in RT.get("more_makers", []):
				var whym := "no plain home"
				for h in game.field.plots.houses.filter(func(hh): return hh.kind != "annex" and hh.get("use", "home") == "home" and int(hh.get("town", 0)) == 0):
					if whym != "":
						game.field.picked = h.m
						whym = game.field.choose_function(str(job))
				print("Routes: one more %s family in %s%s" % [str(job), str(Towns.book(0).name), "" if whym == "" else " REFUSED: " + whym])
			game.field.close_picker()
			game.field.refresh(false)
			print("Routes: a route with no dock at the far end -> ", Routes.cannot(0, 99, "fish", "gozzo", game.field.docks_by_town()))
			var made: Dictionary = Routes.add(0, tid2, str(RT.get("good", "fish")), str(RT.get("boat", "gozzo")), game.field.docks_by_town())
			print("Routes: set up -> %s" % (Routes.words(made.route, game.field.town_names()) if str(made.why) == "" else "REFUSED: " + str(made.why)))
			var shown_at_market := 0
			for dd in int(RT.get("days", 3)):
				var sold_before := 0
				for tid in Towns.ids():
					Trades.day(game.field.trade_by.get(tid, {}), tid)
				var said: String = game.field.routes_day()
				game.field.refresh(false)
				var brought := 0
				for st in game.field.trade_by.get(tid2, {}).get("stalls", []):
					if str(st.get("good", "")) == str(RT.get("good", "fish")):
						brought += int(st.get("brought", 0))
						sold_before += int(st.sold)
				shown_at_market = maxi(shown_at_market, brought)
				print("Routes: day %d -> %s In %s the %s stall has %d brought by boat and sold %d; %s left %d unsold" % [dd + 1, said if said != "" else "no boat came in.", str(nb.name), str(RT.get("good", "fish")), brought, sold_before, str(Towns.book(0).name), int(game.field.trade_by.get(0, {}).get("goods", {}).get(str(RT.get("good", "fish")), {}).get("left", 0))])
			game.field.show_town(tid2)
			print("Routes: the second town's fish lines -> ", game.field.fish_lines().strip_edges().replace("\n", " | "))
			game.field.show_town(0)
			print("Routes: %s" % ("PASS" if str(made.why) == "" and shown_at_market > 0 else "FAIL"))
	if OS.get_cmdline_user_args().has("--outpost"):        # J5: a quarry camp on another island supplies the first town
		var OP: Dictionary = T.get("outpost", {})
		var oi := Island.index_of(str(OP.island))
		var otag := "Outpost: "
		if oi < 0:
			print(otag, "FAIL: no island %s in the sea" % str(OP.island))
		else:
			game.field.show_town(0)
			var hb := Towns.book(0)
			var spot: Vector2 = Vector2(OP.at[0], OP.at[1]) + (Island.isles[oi].at as Vector2)
			Outposts.ready()
			var OB: Dictionary = Outposts.cfg.boats[str(OP.boat)]
			var add := Coin.cost("outpost") + int(OP.get("spare_coin", 60))
			print(otag, "(the script adds %d coin to %s: the camp's price and %d to spare, since the town ends its own script with next to nothing and the boat costs %d a day)" % [add, str(hb.name), int(OP.get("spare_coin", 60)), int(OB.upkeep)])
			hb.purse = int(hb.purse) + add
			var home_stone := Island.resources("stone", 0)
			if not home_stone.is_empty():
				print(otag, "a camp at a quarry rock on the town's own island -> ", game.field.place_service("outpost", home_stone[0].at))
			print(otag, "a camp on open ground far from any resource -> ", game.field.place_service("outpost", (Island.isles[oi].at as Vector2) + Vector2(60, 60)))
			var owhy: String = game.field.place_service("outpost", spot)
			var ring := 1
			while owhy != "" and ring <= 6:                      # nudge it round the rock until the ground takes it
				for k8 in 12:
					if owhy != "":
						owhy = game.field.place_service("outpost", spot + Vector2.from_angle(TAU * k8 / 12.0) * 5.0 * ring)
				ring += 1
			if owhy != "":
				print(otag, "FAIL: no camp could be placed: ", owhy)
			else:
				var cs: Dictionary = game.field.services[-1]
				var oo: Dictionary = cs.outpost
				var ends: Array = game.field.outpost_ends(cs)
				var metres := (ends[0] as Vector2).distance_to(ends[1])
				print(otag, "%s placed on %s at %s (the island's own %s), for %s; the boat crosses %d m from the dock's end %s to %s" % [str(Outposts.cfg.kinds[oo.kind].name), str(OP.island), cs.at, (cs.at as Vector2) - (Island.isles[oi].at as Vector2), str(Towns.book(int(oo.home)).name), int(round(metres)), ends[0], ends[1]])
				oo.boat = "gozzo"
				print(otag, "with a gozzo -> ", Outposts.cannot(oo, metres, game.field.jobless_homes(0).size(), int(hb.purse)))
				oo.boat = str(OP.boat)
				oo.workers = int(OP.workers)
				var stone0 := int(hb.stock.get("stone", 0))
				var purse0 := int(hb.purse)
				var want := 0
				for d in int(OP.days):
					var free: int = game.field.jobless_homes(0).size()
					want += mini(Outposts.crew(oo, free) * int(Outposts.cfg.kinds[oo.kind].per_worker), int(OB.hold))
					var line := PackedStringArray()
					for ph in [0.02, 0.19, 0.5, 0.8, 0.97]:
						var w: Dictionary = Outposts.at(ends[0], ends[1], ph)
						line.append("%.2f %s at (%d, %d)%s" % [ph, str(w.state), int(w.at.x), int(w.at.y), " workers aboard" if bool(w.aboard) else ""])
					print(otag, "day %d, the boat through the day: %s" % [d + 1, "; ".join(line)])
					var s_before := int(hb.stock.get("stone", 0))
					game.field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
					print(otag, "day %d evening: %s Stone at home %d -> %d (%d families were free to go)" % [d + 1, Outposts.words(oo), s_before, int(hb.stock.get("stone", 0)), free])
				var got := int(hb.stock.get("stone", 0)) - stone0
				print(otag, "%s's stone %d -> %d in %d days (the quarry families at home may add their own); the camp should have brought %d" % [str(hb.name), stone0, int(hb.stock.get("stone", 0)), int(OP.days), want])
				print(otag, "PASS" if got >= want and want > 0 else "FAIL")
	for a in OS.get_cmdline_user_args():                   # --dayphase=0.2: the part of the day, for pictures; --stagedemo: three houses part built (C1)
		if a.begins_with("--dayphase="):
			Coin.clock = float(a.trim_prefix("--dayphase=")) * float(Coin.cfg.rent.every_seconds)
		if a == "--stagedemo":
			game.field.stage_demo()
	for a in OS.get_cmdline_user_args():                   # --fnbrush=fishing: drag the function brush along the lane (A4)
		if a.begins_with("--fnbrush="):
			game.field.brush_use = a.trim_prefix("--fnbrush=")
			game.field.set_tool("paint")
			game.field._hover_ok = true
			var before := {}
			for h in game.field.plots.houses:
				if h.kind != "annex":
					before[str(h.get("use", "home"))] = int(before.get(str(h.get("use", "home")), 0)) + 1
			for li in game.field.plots.lines:
				for q in li.pts:
					game.field._hover = q
					game.field.paint_use()
			var said: String = game.field.end_stroke()
			var after := {}
			for h in game.field.plots.houses:
				if h.kind != "annex":
					after[str(h.get("use", "home"))] = int(after.get(str(h.get("use", "home")), 0)) + 1
			print("Play test: the %s brush dragged along every lane -> %s Before %s, after %s" % [game.field.brush_use, said, before, after])
			game.field.brush_use = a.trim_prefix("--fnbrush=")
			game.field.set_tool("paint")


## The approve brush driven by pretend mouse events (--play --brushtest): press, drag, release,
## as a player would, then the same with Shift held to take approval back.
func _brush_test() -> void:
	_testing = true
	for i in 4:
		await game.get_tree().process_frame
	Play.ready()
	game.field.new_game()
	var lane := []
	for q in Play.cfg.test.lane:
		lane.append(Vector2(q[0], q[1]))
	game.field.plots.add_path(lane, false)
	game.field.refresh()
	var count := func() -> int:
		return game.field._usable.filter(func(h): return h.kind != "annex" and Play.is_approved(h)).size()
	var drag := func(spots: Array, shift: bool) -> void:
		for k in spots.size():
			var w := Vector2(spots[k][0], spots[k][1])
			var pos := game.cam.unproject_position(Vector3(w.x, PlotField.height(w.x, w.y), w.y))
			if k == 0:
				var mv := InputEventMouseMotion.new()
				mv.position = pos
				Input.parse_input_event(mv)
				var dn := InputEventMouseButton.new()
				dn.button_index = MOUSE_BUTTON_LEFT
				dn.pressed = true
				dn.position = pos
				dn.shift_pressed = shift
				Input.parse_input_event(dn)
			else:
				var mv2 := InputEventMouseMotion.new()
				mv2.position = pos
				mv2.button_mask = MOUSE_BUTTON_MASK_LEFT
				mv2.shift_pressed = shift
				Input.parse_input_event(mv2)
			await game.get_tree().process_frame
			if k == spots.size() - 1:
				var up := InputEventMouseButton.new()
				up.button_index = MOUSE_BUTTON_LEFT
				up.pressed = false
				up.position = pos
				up.shift_pressed = shift
				Input.parse_input_event(up)
				await game.get_tree().process_frame
	game.field.set_tool("draw")
	await drag.call(Play.cfg.test.brush, false)
	print("Brush test: a drag with the Draw tool -> %d approved (should be 0), %d paths (should be 1)" % [count.call(), game.field.plots.paths.size()])
	game.field.cancel_path()
	game.field.set_tool("approve")
	await drag.call(Play.cfg.test.brush, false)
	var n1: int = count.call()
	print("Brush test: a drag with the brush along the lane -> %d plots approved; %s" % [n1, game.field.note])
	await drag.call((Play.cfg.test.brush as Array).slice(0, 4), true)
	print("Brush test: a Shift-drag over the first few -> %d approved (should be fewer than %d); %s" % [count.call(), n1, game.field.note])
	game.field.brush_btn.pressed.emit()
	await drag.call(Play.cfg.test.brush, false)
	print("Brush test: brush set to 'takes back', a drag along the lane -> %d approved (should be 0)" % count.call())
	game.field.brush_btn.pressed.emit()
	game.field.set_tool("draw")
	_testing = false
	if not "--shots" in " ".join(OS.get_cmdline_user_args()):
		game.get_tree().quit()


## The place tool tried by script (--placetest): what a player's clicks would do.
func _place_test() -> void:
	var say := func(what: String, why: String) -> void:
		print("Place test: %s -> %s; %s" % [what, "placed" if why == "" else why, game.field.reach_note.strip_edges().replace("\n", ", ")])
	var sp: Array = game.field.springs()
	var off: Vector2 = sp[0] + Vector2(40, 3)
	say.call("fountain away from any spring", game.field.place_service("fountain", off))
	say.call("fountain 4 m from the first spring", game.field.place_service("fountain", sp[0] + Vector2(4, 0)))
	say.call("a second fountain on the same spring", game.field.place_service("fountain", sp[0] + Vector2(-2, 1)))
	if game.field.plots.houses.size() > 0:
		say.call("shrine inside a house", game.field.place_service("shrine", game.field.plots.houses[0].c))
	say.call("shrine beside the fountain (too close)", game.field.place_service("shrine", sp[0] + Vector2(1.5, 0)))
	say.call("shrine 6 m from the fountain", game.field.place_service("shrine", sp[0] + Vector2(6, 0)))
	say.call("market stall", game.field.place_service("market_stall", sp[0] + Vector2(-6, 2)))
	say.call("wood store", game.field.place_service("wood_store", sp[0] + Vector2(0, 7)))
	PlotField.fountains_anywhere = true
	say.call("fountain away from any spring, with 'anywhere' on", game.field.place_service("fountain", off))
	PlotField.fountains_anywhere = false
	if game.field.plots.houses.size() > 0:                     # v1.57: nothing is placed hard against a house
		var hs: Dictionary = game.field.plots.houses[0]
		say.call("wood store just outside a house wall (too close)", game.field.place_service("wood_store", (hs.a as Vector2) - (hs.back as Vector2) * 1.2))
	if Growth.on and game.field._empty.size() > 0:             # and no house is built where a placed thing stands
		var spot: Vector2 = game.field._empty[0].c
		for e in game.field._empty:
			if e.kind != "annex":
				spot = e.c
				break
		say.call("shrine on an empty plot at %s" % spot, game.field.place_service("shrine", spot))
		Growth.families += 400
		game.field.refresh(false)
		var clash := 0
		for h in game.field.plots.houses:
			for sv in game.field.services:
				if Plots._overlap(h.poly, PlotField.service_square(sv.at)):
					clash += 1
		print("Place test: the town grown to full with %d things placed -> %d houses, %d plots kept empty for them, %d houses touching a placed thing" % [game.field.services.size(), game.field.plots.houses.size(), game.field.blocked, clash])
	print("Place test: remove the nearest thing to the first spring -> %s; %d left" % [str(game.field.remove_service(sp[0])), game.field.services.size()])
