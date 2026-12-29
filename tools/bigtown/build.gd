extends "res://scripts/fresh_plots.gd"
## O15 (28 Dec 2026): builds the test towns of 250, 500 and 1,000 families, the same every time: lanes, squares, buildings, boats and terraces with the game's
## own tools, plots drawn along the lanes with the Plots tool's own code, trades by what so many families need. Then families and house levels are put in, and
## the game's own rules run until all is settled. What to build: towns.json beside this file.
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=<this> --size=250 --slot=town250 [--days=12]
const QA := preload("res://tests/qa/qa.gd")
var T := {}
var tid := 0
var off := Vector2.ZERO
var day := 0
var bad := 0
var t00 := Time.get_ticks_msec()

func p2(q: Array) -> Vector2: return Vector2(q[0], q[1]) + off
func p(t: String) -> void: print("BT %5.1fs %s" % [(Time.get_ticks_msec() - t00) / 1000.0, t])

func run(main) -> void:
	m = main; f = m.field
	Play.ready(); Play.cfg["autosave"] = false
	Engine.time_scale = 0.0
	m.get_viewport().disable_3d = true
	T = JSON.parse_string(FileAccess.get_file_as_string(QA.arg("spec", (get_script() as Script).resource_path.get_base_dir() + "/towns.json")))
	FreshStart.ready(); cfg = FreshStart.cfg.drawn.duplicate(true)
	cfg.shapes_most = 90
	cfg.look_out = [1.0, 3.0, 4.8]                            # (lanes lie closer together in a grown town than the scripted player looks for)
	cfg.along_least = 5.0; cfg.along_some = 9.0
	cfg.deep = [9.0, 7.0, 5.4]
	f.new_game()
	for i in 3: await m.get_tree().process_frame
	Growth.speed = "paused"
	Founding.cfg()["on"] = false                              # a later town is founded at once
	for isle in Island.isles: Chart.seen[str(isle.name)] = true
	var size := QA.arg("size", "250")
	for name in T.sizes[size]:
		town(str(name), T.sizes[size][name], T.towns[name])
	for t in T._n: plots_of(int(t))
	Founding.cfg()["on"] = true
	for r in T.routes.get(size, []): route(r)
	people(size)
	for tid0 in Towns.ids(): f.show_town(int(tid0)); break
	await live(int(QA.arg("help", "8")), int(QA.arg("days", "12")))
	plan_out()
	var slot := QA.arg("slot", "town" + size)
	p("saved %s: %s" % [slot, SaveGame.save(f, slot)])
	if QA.arg("out") != "": DirAccess.copy_absolute(ProjectSettings.globalize_path(SaveGame.path(slot)), QA.arg("out"))
	p("END bad %d" % bad)
	m.get_tree().quit()

func rich() -> void:
	for g in T.rich: Stock.put(tid, str(g), maxi(0, int(T.rich[g]) - int(Towns.book(tid).stock.get(g, 0))), "made", "plain" if g == "stone" else null)
	Towns.book(tid).purse = 9000

func place(kind: String, at: Vector2, step := 2.5, rings := 14) -> bool:
	rich()
	var why := "-"
	for ring in rings + 1:
		for k in (1 if ring == 0 else 16):
			why = f.place_service(kind, at + Vector2.from_angle(TAU * k / 16.0) * step * ring)
			if why == "":
				var s: Dictionary = f.services[-1]
				if not Towns.is_well(kind) and int(s.get("town", tid)) != tid:
					f.remove_service(s.at); why = "another town's"; continue
				if not Towns.is_stall(kind): p("   placed %s" % kind)
				return true
	p("NOT placed %s near %s: %s" % [kind, at - off, why]); bad += 1
	return false

func town(name: String, n: Dictionary, D: Dictionary) -> void:
	off = Island.isles[Island.index_of(str(D.island))].at
	var had := Towns.ids(false)
	tid = int(had[0]) if not had.is_empty() else 0
	for isle in Island.isles: Chart.seen[str(isle.name)] = true
	if not had.is_empty() and bool(Towns.book(tid).founded): rich()
	for ring in 5:
		var why: String = f.place_service("fountain", p2(D.well) + Vector2(ring, 0))
		if why == "": break
		p("well %s: %s" % [name, why])
	tid = int(f.services[-1].town)
	Towns.book(tid)["founded"] = true
	p("== %s: town %d '%s'" % [name, tid, Towns.book(tid).name])
	var lanes: Dictionary = T.lanes[str(D.island)]
	for l in n.lanes:
		f.plots.add_path((lanes[l] as Array).map(p2), false)
	f.refresh()
	f.show_town(tid)
	for i in int(n.get("grow_piazza", 0)):
		rich()
		p("piazza grows: %s" % f.enlarge_piazza(f.services[-1]))
	for z in n.get("second_wells", []):
		rich(); p("second well: %s" % f.place_service(str(Towns.cfg.second_well.kind), p2(z)))
	for z in n.get("piazzettas", []): piazzetta(p2(z), float(z[2]), float(z[3]))
	for q in n.get("quays", []):
		rich()
		var pts: Array = (q as Array).map(p2)
		var P: Dictionary = f.quays().look(pts)
		p("quay: %s %s" % [P.get("why", "?"), f.quays().build(P) if not P.is_empty() and str(P.get("why", "")) == "" else "no"])
	for s in n.services:
		place(str(s[0]), p2([s[1], s[2]]), float(s[3]) if s.size() > 3 else (1.5 if Towns.is_stall(str(s[0])) else 2.5), 16)
	for w in n.get("terraces", []): terrace(w)
	f.refresh()
	p("terraces %d" % Terraces.walls.size())
	T["_n"] = T.get("_n", {}); T._n[tid] = n; n["name"] = name; n["island"] = D.island
	var b: Dictionary = f.boat_book(tid)
	for k in n.boats: b.boats[k] = int(n.boats[k])

func plots_of(t: int) -> void:
	tid = t; var n: Dictionary = T._n[t]; var name: String = n.name
	f.show_town(tid)
	# the plots, along the lanes, nearest the well first
	for sq in f.services.filter(func(x): return Towns.has_piazza(str(x.kind)) or Towns.is_piazzetta(str(x.kind))):
		if int(sq.town) == tid: round_square(sq)
	p("round the squares: %d houses" % homes_in())
	var c := 0
	while homes_in() < int(n.houses) and c < 120:
		c += 1
		var part := next_part(tid, 3)
		if part.is_empty():
			p("no free ground left: %d houses of %d" % [homes_in(), int(n.houses)]); break
		shape(part)
	var cot: Array = f.plots.houses.filter(func(h): return h.has("cottage") and not Play.is_approved(h) and f.owner_town(h.m, true) == tid)
	if not cot.is_empty(): p("%d cottages by the cisterns: %s, now %d houses" % [cot.size(), f.zd_approve(cot), homes_in()])
	p("%s: %d houses planned, %d shapes, %d empty" % [name, homes_in(), shapes, empty])

func homes_in() -> int:
	var c := 0
	for i in Play.approved_town.size(): c += int(int(Play.approved_town[i]) == tid)
	return c

func shape(part: Dictionary) -> void:
	PlotDraw.drawing = []
	f.tool = "zone"
	for q in part.spots:
		var hit: Dictionary = f.zd_hit(f.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, 0, q.y))) if false else {}
		PlotDraw.drawing.append(PlotDraw.snap(q, f.zd_rings(), 0.6) if hit.is_empty() else hit)
	shapes += 1
	if shapes % 5 == 0: p("   shape %d, %d houses" % [shapes, homes_in()])
	var was := homes_in()
	f.zd_finish()
	var said1 := str(f.note)
	f.zd_approve_all()
	if homes_in() == was:
		empty += 1
		if empty < 40: p("   shape without a house: %s | %s | lane %d %d-%d side %d" % [said1, f.note, part.li, part.a, part.b, part.side])
		if int(part.li) >= 0:
			if float(part.b) - float(part.a) > 12.0:             # he tries a shorter one, at either end
				for hf in [[part.a, (part.a + part.b) / 2], [(part.a + part.b) / 2, part.b]]:
					var q: Dictionary = part.duplicate(); q.a = hf[0]; q.b = hf[1]; q["spots"] = _spots(q)
					if (q.spots as Array).size() >= 3: shape(q)
			else: _tried.append(PackedVector2Array(part.spots))
	PlotDraw.drawing = []
	if not PlotDraw.zones.is_empty(): f.zd_bin_all()

## Houses round a square, face to it, where nothing stands yet.
func round_square(s: Dictionary) -> void:
	var poly := PackedVector2Array(Array(f.service_shape(s, 0.0)))
	if Geometry2D.is_polygon_clockwise(poly): poly.reverse()
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]
		var n := (b - a).normalized().orthogonal()
		if Geometry2D.is_point_in_polygon((a + b) / 2 + n * 0.2, poly): n = -n
		var long := a.distance_to(b); var k := maxi(1, roundi(long / 14.0))
		if long < 5.0: continue
		for j in k:
			var q0 := a.lerp(b, float(j) / k); var q1 := a.lerp(b, float(j + 1) / k)
			shape({"spots": [q0 + n * 0.1, q1 + n * 0.1, q1 + n * 7.5, q0 + n * 7.5], "li": -1, "a": i, "b": j, "side": 0})

func piazzetta(at: Vector2, w: float, d: float) -> void:
	rich()
	var why := ""
	for ring in 9:
		for k in (1 if ring == 0 else 12):
			for a in 6:
				var c := at + Vector2.from_angle(TAU * k / 12.0) * 1.5 * ring
				var x := Vector2.from_angle(PI * a / 6.0); var y := x.orthogonal()
				var poly := PackedVector2Array([c - x * w / 2 - y * d / 2, c + x * w / 2 - y * d / 2, c + x * w / 2 + y * d / 2, c - x * w / 2 + y * d / 2])
				var L: Dictionary = f.plots.nearest(c)
				why = str(f.piazzetta_plan(poly).why)
				if why == "" and float(L.dist) < maxf(w, d) / 2 + 4.0:
					why = f.place_piazzetta(poly)
					if why == "": return
	p("NO piazzetta near %s: %s" % [at - off, why]); bad += 1

func terrace(w: Array) -> void:                              # [crop, x, z, x2, z2, least long]
	rich()
	var tool: TerraceTool = f.terraces()
	tool.crop = str(w[0])
	var from := p2([w[1], w[2]]); var way := p2([w[3], w[4]]) - from
	var stop := Terraces.town_stop(f, from, 110.0)
	for ring in 12:
		for k in (1 if ring == 0 else 12):
			var on_it := Terraces.snap(from + Vector2.from_angle(TAU * k / 12.0) * 3.0 * ring)
			if on_it.is_empty() or tool.not_here(on_it.at) != "": continue
			for dir in [way, -way]:
				var plan := Terraces.Draft.new(on_it.at, stop, on_it.K).to(on_it.at + dir)
				if plan.ok and float(plan.long) >= float(w[5]) and Terraces.joins(plan).is_empty():
					var n := Terraces.walls.size()
					f.set_tool("terrace"); tool.choose(str(w[0]))
					for q in [on_it.at, plan.at]:
						f._hover = q; tool.click()
					tool.finish()                                 # (TH1: the second click makes it a plan)
					f.set_tool("select")
					if Terraces.walls.size() > n: return
	p("NO terrace %s" % [w]); bad += 1

func route(r: Dictionary) -> void:
	var ids := Towns.ids()
	if ids.size() <= int(r.to): return
	var made: Dictionary = Routes.add(int(ids[int(r.from)]), int(ids[int(r.to)]), str(r.good), str(r.boat), f.docks_by_town(), r.get("opts", {}))
	if str(made.why) != "": p("route %s: %s" % [r, made.why]); bad += 1

## Levels, trades and families.
func people(size: String) -> void:
	f.refresh()
	for t in T._n:
		tid = int(t); var n: Dictionary = T._n[t]
		var well: Vector2 = Towns.book(tid).at
		var rng := RandomNumberGenerator.new(); rng.seed = 15 + tid
		var hs: Array = f._planned.filter(func(h): return h.kind != "annex" and Play.is_approved(h) and Play.plot_town(h) == tid)
		var key := {}
		for h in hs: key[Play.plot_id(h)] = (h.m as Vector2).distance_to(well) + rng.randf() * 70.0
		hs.sort_custom(func(a, b): return key[Play.plot_id(a)] < key[Play.plot_id(b)])
		var lv := []
		var sh: Array = n.levels                                  # share of houses at level 5, 4, 3, 2 (the rest at 1)
		for i in hs.size():
			var q := (i + 0.5) / hs.size()
			var L := 5
			for s in sh:
				if q < float(s): break
				q -= float(s); L -= 1
			lv.append(maxi(1, L))
		var sum := 0
		for i in hs.size():
			f.households.house_levels[f.house_id(hs[i])] = lv[i]
			sum += lv[i]
		Play.waiting_by[tid] = sum
		p("town %d: %d houses, %d families to come" % [tid, hs.size(), sum])
	for t in T._n: Play.arrived += int(Play.waiting_by[t])
	f.refresh()
	var low := 0
	for h in f.plots.houses:                                    # homes on rainwater stop at level 2
		var id: String = f.house_id(h) if h.kind != "annex" else ""
		if id != "" and Cisterns.capped(str(f.households.water_from.get(id, {}).get("by", "")), f.households.house_level_of(id)):
			f.households.house_levels[id] = Cisterns.level_most(); low += 1
	p("%d houses on rainwater, now level %d at most" % [low, Cisterns.level_most()])
	for t in T._n: trades(int(t))
	f.refresh()

## How many FAMILIES work at each trade: every family of a house does what its house does.
func trades(t: int, later := false) -> void:
	tid = t; rich()
	var n: Dictionary = T._n[t]
	for w in n.trades:
		if (w in ["lemon_grower", "winemaker", "olive_grower"]) != later: continue
		var got := 0
		var last := ""
		for h in plain(t):
			if got >= int(n.trades[w]): break
			f.picked = h.m
			var why := Uses.choose(f.plots.houses, h, str(w)) if str(w) != "press" else str(f.presses().make(h))
			if why == "":
				got += maxi(int(Play.homes.get(Play.plot_id(h), 1)), int(f.households.house_levels.get(f.house_id(h), 1)))      # (as many as it will hold: at the start one family lives in each)
				h["use"] = str(w)                               # (the game writes it at its next round only: without this the next trade took the same house again)
			else: last = why
		if got < int(n.trades[w]): p("town %d: only %d of %d %s: %s" % [t, got, int(n.trades[w]), w, last])
	f.close_picker()
	p("town %d: families by trade %s" % [t, uses(t)])

func uses(t: int) -> Dictionary:
	var by := {}
	for h in f.plots.houses:
		if h.kind != "annex" and int(h.get("town", 0)) == t: by[str(h.get("use", "home"))] = int(by.get(str(h.get("use", "home")), 0)) + int(Play.homes.get(Play.plot_id(h), 0))
	return by

func plain(t: int) -> Array:
	var out: Array = f.plots.houses.filter(func(h): return h.kind != "annex" and str(h.get("use", "home")) == "home" and int(h.get("town", 0)) == t and int(Play.homes.get(Play.plot_id(h), 0)) > 0)
	var rng := RandomNumberGenerator.new(); rng.seed = 7
	out.sort_custom(func(a, b): return int(a.seed) % 997 < int(b.seed) % 997)
	return out

## The game's own days. In the first `help` days the stock is filled up each morning (as if it had been earned over the months before); after that nobody helps.
func live(help: int, days: int) -> void:
	var dt := float(Coin.cfg.rent.every_seconds) / 240.0
	Growth.speed = "slow"
	for t in T._n:
		tid = int(t); rich()
		for g in T.start: Stock.put(tid, str(g), int(T.start[g]), "made", "plain" if g == "stone" else null)
	for d in days:
		day += 1
		var t0 := Time.get_ticks_msec()
		for t in T._n:
			tid = int(t)
			if d < help: rich()
			else:
				if d == help: Towns.book(tid).purse = int(T.purse)
				f.approve_all_upgrades(tid)
			for wy in f.trade_by.get(tid, {}).get("why", []):
				if str(wy.reason) == "no_hull" and d < help:
					var b: Dictionary = f.boat_book(tid); b.boats["gozzo"] = int(b.boats.get("gozzo", 0)) + 1
		if d == days - 1: builders()
		var d0 := Coin.rent_days
		while Coin.rent_days == d0: f._play_tick(dt)
		if d == 1:
			for t in T._n: trades(int(t), true)
			f.refresh()
		facts(d == days - 1)
		p("day %d took %d ms, works %d" % [day, Time.get_ticks_msec() - t0, BuildingWorks.list.size()])
		if d % 4 == 0: await m.get_tree().process_frame

## Building works going on in the saved game: one house in sixteen is being raised a level, its goods taken from the town's stock.
func builders() -> void:
	for t in T._n:
		tid = int(t); var n := 0
		for h in plain(tid):
			var id: String = f.house_id(h); var lv: int = f.households.house_level_of(id)
			if lv >= 4 or BuildingWorks.has(id) or n > int(f.plots.houses.size() / 16.0 / T._n.size()): continue
			if str(f.households.water_from.get(id, {}).get("by", "")).begins_with("cistern"): continue
			var cost: Dictionary = f.upgrade_cost_in(tid, lv + 1)
			for g in cost:
				if g != "coin" and Records.is_stored(str(g)): Stock.put(tid, str(g), -int(cost[g]), "used", null)
			f._works_start(id, lv + 1, tid, cost, 0); n += 1
	f.refresh()
	p("building works begun: %d" % BuildingWorks.list.size())

func facts(long: bool) -> void:
	for t in T._n:
		var b := Towns.book(int(t)); var sum: Dictionary = f.town_sum.get(int(t), {})
		var nd := []
		for k in sum.get("needs", {}):
			if int(sum.needs[k][0]) < int(sum.needs[k][1]): nd.append("%s %d/%d" % [k, sum.needs[k][0], sum.needs[k][1]])
		p("day %d %-12s fam %d lv %s wealth %d%% purse %d | short %s" % [day, b.name, Play.families(int(t)), sum.get("levels"), int(100 * float(sum.get("wealth", 0))), b.purse, ", ".join(nd)])
		var L: Dictionary = LiveFish.towns.get(int(t), {})
		p("     stock %s | loads %d busy %d hungry %d" % [b.stock, L.get("loads", {}).size(), L.get("busy", {}).size(), int(L.get("hungry", {}).size())])
		var gd := []
		for g in ["wood", "fish", "tuna", "anchovies", "shellfish", "lemons", "bread", "wine", "clothing", "fibre", "salted_fish", "pottery"]:
			var R := Records.latest_by([int(t)], g); var at := {}
			for pl in L.get("places", {}):
				var kd := str(pl).get_slice(":", 0); var hv := LiveFish.held_food(L, str(pl), g)
				if hv > 0: at[kd] = int(at.get(kd, 0)) + hv
			gd.append("%s %d>%d %s" % [g, int(R.get("made", 0)), int(R.get("bought", 0)), at])
		p("     goods %s" % "; ".join(gd))
		p("     carriers %s" % L.get("plan", {}).get("carriers", {}))
		var wy := {}; var ex := {}
		for w in f.trade_by.get(int(t), {}).get("why", []): wy[str(w.reason)] = int(wy.get(str(w.reason), 0)) + 1; ex[str(w.reason) + " " + str(w.get("job", w.get("id", "")))] = str(w).left(260)
		if long or day % 4 == 1:
			p("     idle %s" % wy)
			var by := {}
			for k in ex:
				var ke: String = k.get_slice(" ", 0)
				by[ke] = int(by.get(ke, 0)) + 1
				if by[ke] < 4: p("       %s" % str(ex[k]).get_slice('"words"', 1).left(170))

## Everything's outline, for a drawing of the plan (planpic.py).
func plan_out() -> void:
	var o := {"houses": [], "services": [], "lanes": [], "walls": []}
	for h in f.plots.houses:
		if h.kind != "annex": o.houses.append([(h.poly as Array).map(func(q): return [q.x, q.y]), int(h.get("level", 1)), str(h.get("use", "home"))])
	for s in f.services: o.services.append([Array(f.service_shape(s, 0.0)).map(func(q): return [q.x, q.y]), str(s.kind)])
	for ln in f.plots.lines: o.lanes.append(Array(ln.pts).map(func(q): return [q.x, q.y]))
	for w in Terraces.walls: o.walls.append([str(w.get("crop", "")), str(w.get("poly", []))])
	var taken := _taken(); o["free"] = []
	for li in f.plots.lines.size():
		for side in [1.0, -1.0]:
			var ln: Dictionary = f.plots.lines[li]
			for a in int(float(ln.cum[ln.cum.size() - 1])) + 1:
				var why := ""
				for out in cfg.look_out:
					var q := beside(li, a, side, float(out))
					if Island.which(q.x, q.y) < 0 or PlotField.height(q.x, q.y) < float(cfg.dry_m): why += "S"
					if float(f.plots.nearest(q).dist) < f.plots.half_w + float(out) - 0.4: why += "L"
					for t in taken:
						if (t.box as Rect2).has_point(q) and Geometry2D.is_point_in_polygon(q, t.poly): why += "T" if not _tried.has(t.poly) else "X"
				if _too_steep(beside(li, a, side, 0.0), beside(li, a, side, 4.0)): why += "W"
				var q3 := beside(li, a, side, 3.0)
				o.free.append([q3.x, q3.y, why])
	o["isles"] = Island.isles.map(func(i): return [str(i.name), i.at.x, i.at.y])
	FileAccess.open((get_script() as Script).resource_path.get_base_dir() + "/plan_%s.json" % QA.arg("size", "250"), FileAccess.WRITE).store_string(JSON.stringify(o))
