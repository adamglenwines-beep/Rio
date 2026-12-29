extends RefCounted
## COT2: what the ground shows with the plots or a cistern in hand, against the rules themselves, on a late save.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/well_ground.gd
## 1. every few squares of the picture: does it say the same as the rule for plots (water_efforts)?  2. can a cistern stand where it says so (a dry run of the place tool)?
## 3. cottages planned round trial cisterns: outside every well's reach, and in reach of food where it is green.  4. no cottage past level 2.  5. what a picture of the game costs while it is worked out.
var m
var f: PlotField
var bad := 0
var n_ok := 0


func ok(yes: bool, what: String) -> void:
	n_ok += 1
	bad += 0 if yes else 1
	print("Wells: %s %s" % ["ok   " if yes else "FAULT", what])


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 900:
		await m.get_tree().process_frame
		if i > 60 and f._steps.is_empty() and not f.town_behind():
			break
	ok(f.well_view == null, "nothing is made before a plots tool or a cistern is in hand")
	f.set_tool("zone")
	ok(f.well_view != null and f.well_shown() == "plots" and not f.water_shown(), "with the plots in hand the ground is shown, and not the marks along the lanes too")
	var G: WellGround = f.well_view.ground
	var most := 0
	var frames := 0
	while G.version == 0 and frames < 3000:
		var t := Time.get_ticks_usec()
		G.look(t + int(float(WellGround.C().ms) * 1000.0))
		most = maxi(most, Time.get_ticks_usec() - t)
		frames += 1
		await m.get_tree().process_frame
	var kinds := {}
	for c in G._vals:
		var kind := str(G._vals[c].get("worth", "-")) + (" fits" if bool(G._vals[c].get("fits", false)) else "")
		kinds[kind] = int(kinds.get(kind, 0)) + 1
	print("Wells: squares by what a cistern is worth there (- = a well reaches it, or no lane): %s; %d homes" % [str(kinds), G._homes.size()])
	print("Wells: %d squares, %d ms in all, in %d pictures, the dearest %.1f ms" % [G._cells.size(), G.ms, frames, most / 1000.0])
	print("Wells: the longest piece of each, ms: %s" % str(G.dearest))
	var v := G.version
	for i in 30:
		await m.get_tree().process_frame
	ok(G.version == v and not G.busy(), "nothing is worked out again while nothing changes")
	if OS.get_cmdline_user_args().has("--dear"):                 # which squares take long, and what of it
		for what in ["hooks", "fits", "homes"]:
			var L := []
			for c: Vector2i in G._cells:
				if not G._vals.has(c) or what != "hooks" and not G._vals[c].has("worth"):
					continue
				var t := Time.get_ticks_usec()
				var at := Vector2(c) * float(WellGround.C().cell)
				if what == "hooks":
					f.households._hooks_work(at, f.lane_y_at(at))
				elif what == "fits":
					G.fits(at)
				else:
					G._homes_of(c, int(G._vals[c].town))
				L.append([(Time.get_ticks_usec() - t) / 1000.0, c])
			L.sort_custom(func(x, y): return x[0] > y[0])
			print("Wells: dear %s: %s, in the middle %s" % [what, str(L.slice(0, 5)), str(L[L.size() / 2][0])])
	# 1. the picture and the rule for plots
	var cell := float(WellGround.C().cell)
	var tried := 0
	var wrong := 0
	var dry := 0
	var watered := WaterLine.towns_with_water(f.services)
	for i in range(0, G._cells.size(), 5):
		var c: Vector2i = G._cells[i]
		if not G._vals.has(c):
			continue
		var at := Vector2(c) * cell
		var S := [{"at": at, "y": f.lane_y_at(at), "town": f.owner_town(at, true)}]
		S[0]["effort"] = float(f.water_efforts(S)[0])
		var no_well := not WaterLine.beyond(S, watered).is_empty() or watered.has(int(S[0].town)) and str(f.water_by[0]) == Cisterns.KIND
		var P := G.picture
		var px := Vector2i(((at - P.box.position) / cell).floor())
		var says := int(P.bytes[(px.y * int(P.w) + px.x) * 4]) >= WellGround.EDGE
		tried += 1
		dry += 1 if no_well else 0
		wrong += 0 if says == no_well and says == WellGround.dry(G.spot(at)) else 1
	ok(wrong == 0 and tried > 50, "the ground says what the plots' rule says: %d spots, %d of them without a well in reach, %d differ" % [tried, dry, wrong])
	# 2. where a cistern can stand
	f.place_kind = Cisterns.KIND
	f.set_tool("place")
	var both := [0, 0, 0, 0]
	var why := {}
	for i in range(0, G._cells.size(), 9):
		var c: Vector2i = G._cells[i]
		var V: Dictionary = G._vals.get(c, {})
		if not bool(V.get("fits", false)) and str(V.get("worth", "room")) == "room":
			continue
		var w: String = f.place_service(Cisterns.KIND, f.place_spot(Cisterns.KIND, Vector2(c) * cell), false, true)
		if w.begins_with("It needs") or w.begins_with("It costs"):      # (coin, stone, lime: not the ground's part)
			w = ""
		var k := (2 if bool(V.fits) else 0) + (1 if w == "" else 0)
		both[k] += 1
		if k == 1 or k == 2:
			why[w.left(40)] = int(why.get(w.left(40), 0)) + 1
	ok(both[1] + both[2] <= maxi(1, (both[0] + both[3]) / 12), "a cistern goes where the ground says so: %d yes, %d no, %d it says no and it can, %d it says yes and it cannot %s" % [both[3], both[0], both[1], both[2], str(why)])
	# 3. cottages round trial cisterns
	var here := {"": [0, 0, 0, 0], "food": [0, 0, 0, 0], "room": [0, 0, 0, 0]}
	var near := 0
	var list := G._cells.filter(func(c): return str(G._vals.get(c, {}).get("worth", "x")) != "x" and G.fits(Vector2(c) * cell))
	for i in range(0, list.size(), maxi(1, list.size() / 24)):
		var at := Vector2(list[i]) * cell
		var kind := str(G._vals[list[i]].worth)
		var s := {"kind": Cisterns.KIND, "at": at, "y": f.height(at.x, at.y), "town": int(G._vals[list[i]].town)}
		f.services.append(s)
		var A: Dictionary = f._cot_ask(s)
		var L: Array = [] if A.is_empty() else Cottages.plan(at, A.room, A.pts, f.plots.half_w, f.height, A.keep, A.wet)
		f.services.pop_back()
		here[kind][0] += 1
		here[kind][3] += 1 if L.is_empty() else 0
		if OS.get_cmdline_user_args().has("--why") and L.is_empty() != (kind == "room"):
			var ds := G._homes.map(func(H): return at.distance_to(H[0]))
			ds.sort()
			var wf := []
			if not A.is_empty():
				var full := func(ps: Array) -> Array:
					var r: Array = A.wet.call(ps)
					if ps.size() == 1:
						wf.append([ps[0].round(), r[0], str(f.water_by[0])])
					return r
				Cottages.plan(at, A.room, A.pts, f.plots.half_w, f.height, A.keep, full)
			print("Wells: at the door %s" % str(wf.slice(0, 6)))
			print("Wells: why %s: %s, homes near %s, asked %s, %s" % [str(at), kind, str(ds.slice(0, 4)), "nothing" if A.is_empty() else str(A.room), str(Cottages.why)])
		for c in L:
			var S := G.spot(Cottages.door_of(c))
			near += 1 if WaterLine.in_reach(float(S.well)) else 0
			here[kind][1] += 1
			here[kind][2] += 1 if float(S.food) <= WellGround.food_reach() else 0
	ok(near == 0, "no cottage comes up in reach of a well (%d would)" % near)
	print("Wells: cisterns on green %s, on yellow %s, where no home has room %s [cisterns, cottages, of them in reach of food, cisterns without one]" % [str(here[""]), str(here.food), str(here.room)])
	# 4. the level
	f.walk_map()
	ok(Cottages.capped("cot:5", 2) and not Cottages.capped("cot:5", 1) and not Cottages.capped("12.0,4.0", 4), "a cottage is held at level 2, another house is not")
	var cots := Play.fixed.keys().filter(func(q): return Cottages.is_id(str(q)))
	print("Wells: cottages here: %s" % str(cots.map(func(q): return [q, f.households.house_level_of(str(q)), str(f.households.water_from.get(str(q), {}).get("by", "")), Upgrades.ready.has(str(q))])))
	ok(cots.all(func(q): return f.households.house_level_of(str(q)) < 2 or not Upgrades.ready.has(str(q))), "no cottage at its top is ready to move up")
	# 5. off again
	f.set_tool("select")
	for i in 60:
		await m.get_tree().process_frame
	ok(f.well_view._on == 0.0, "with another tool in hand nothing is shown")
	print("Wells: %d checks, %d failed" % [n_ok, bad])
	m.get_tree().quit(1 if bad > 0 else 0)
