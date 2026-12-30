extends RefCounted
## VEG1 (30 Dec 2026): what vegetables do for a saved town that has filled every gap it can with a vegetable plot (and for the gardens of its cottages): how many there are, who tends them, what share of
## all food they are over some days, whether the records add up, what the cards say, and what the days cost the processor. Lines begin with "Veg"; the last one counts what was wrong.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/gardens.gd [--days=10] [--gaps=0: fill none] [--off: gardens feed nobody, to compare] [--season=3: begin in winter]
##   [--stall: a lemon stall is put on each main piazza that has none in its town] [--bycot: and a lane from there to a cottage] [--from=3: the days counted begin so late] [--save=<slot>] [--out=<dir>: pictures]
const QA := preload("res://tests/qa/qa.gd")
const Fills := preload("res://scripts/gap_fills.gd")
var f: PlotField
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Veg %s: %s" % ["ok   " if ok else "WRONG", words])


func run(m) -> void:
	f = m.field
	Play.ready()
	Play.cfg["autosave"] = false
	Gardens.ready()
	Gardens.cfg["on"] = not OS.get_cmdline_user_args().has("--off")
	for i in 6:
		await m.get_tree().process_frame
	if QA.arg("season", "") != "":
		var per := int(RealCarry.cfg.seasons.per_season)
		while SaltPans.season(Records.today) != int(QA.arg("season", "3")):
			Records.today += per - (Records.today - 1) % per
	if OS.get_cmdline_user_args().has("--stall"):
		for tid in Towns.ids():
			if not f.services.any(func(s): return str(s.kind) == "lemon_stall" and int(s.get("town", 0)) == tid):
				_stall(tid)
	if QA.arg("gaps", "1") != "0":
		await _fill(m)
	f.refresh(false)
	for i in 4:
		await m.get_tree().process_frame
	_who()
	_cards()
	await _days(m)
	if QA.arg("out", "") != "":
		await _pictures(m)
	if QA.arg("save", "") != "":
		SaveGame.save(f, QA.arg("save", ""))
	if OS.get_cmdline_user_args().has("--why"):
		for tid in Towns.ids():
			var w: Dictionary = f.trade_by.get(tid, {})
			print("Veg why: town %d: trips %s | makers %s | %s" % [tid, str(w.get("trips", [])), str(w.get("makers", [])), str((w.get("goods", {}) as Dictionary).get(Gardens.good(), {}))])
	print("Veg: %d wrong" % bad)
	m.get_tree().quit()


func _stall(tid: int) -> void:
	var c: Vector2 = Towns.book(tid).at
	if OS.get_cmdline_user_args().has("--bycot"):             # (and a lane from the piazza to its first cottage's own lane)
		Gardens.know(f.households_town().houses, f.households_town().services)
		for g in Gardens.list:
			if g.cottage and int(g.town) == tid:
				var to: Vector2 = f.plots.nearest(g.at).point
				var line := []
				for k in 13:
					line.append(c.lerp(to, k / 12.0))
				f.plots.add_path(line, false)
				f.refresh()
				f.finish_steps()
				break
	var whys := {}                                             # (why not, and how often)
	for r in [6.0, 9.0, 12.0, 16.0, 20.0, 25.0]:
		for k in 16:
			var p: Vector2 = c + Vector2.from_angle(TAU * k / 16.0) * r
			var was := f.services.size()
			Towns.book(tid).purse = int(Towns.book(tid).purse) + 200
			var why: String = str(f.place_service("lemon_stall", p))
			whys[why] = int(whys.get(why, 0)) + 1
			if f.services.size() > was:
				print("Veg: a lemon stall for town %d, %.0f m from its well" % [tid, r])
				return
	print("Veg: no room for a lemon stall in town %d: %s" % [tid, whys])


## Every gap beside a house, as tests/qa/gaps.gd looks for them.
func _fill(m) -> void:
	var G = f.gaps()
	var n := 0
	var no := 0
	var t0 := Time.get_ticks_msec()
	for h in f.plots.houses.duplicate():
		if str(h.get("kind", "")) == "annex":
			continue
		for k in 10:
			var p: Vector2 = (h.c as Vector2) + Vector2.from_angle(TAU * k / 10.0) * 8.0
			if not Fills.at(p).is_empty():
				continue
			var g: Dictionary = G.ground.look(p, 1.0e6)
			if not g.has("poly"):
				continue
			G.ground.plan(g)
			if str(g.why) != "" or float(g.area) <= float(Fills.cfg.small_most):
				no += 1
				continue
			var b := Towns.book(f.owner_town(Quay.box_of(g.poly).get_center()))
			b.purse = int(b.purse) + 500
			b.stock["stone"] = int(b.stock.get("stone", 0)) + 100
			var made: Dictionary = G.build("vegetables", g)
			n += 1 if not made.is_empty() else 0
			b.purse = int(b.purse) - 500
			b.stock["stone"] = maxi(0, int(b.stock.get("stone", 0)) - 100)
		if n % 20 == 0:
			await m.get_tree().process_frame
	print("Veg: %d vegetable plots made in every gap over %d m2 (%d spots too small or too steep), %.0f s" % [n, int(Fills.cfg.small_most), no, (Time.get_ticks_msec() - t0) / 1000.0])


func _who() -> void:
	var town := f.households_town()
	Gardens._key = 0
	var t0 := Time.get_ticks_usec()
	Gardens.know(town.houses, town.services)
	var t1 := Time.get_ticks_usec()
	Gardens.know(town.houses, town.services)
	print("Veg: who tends which: %.2f ms when something changed, %.2f ms when not" % [(t1 - t0) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0])
	var seen := {}
	for g in Gardens.list:
		if str(g.home) != "":
			say(not seen.has(g.home), "one garden to a home (%s)" % g.home) if seen.has(g.home) else null
			seen[g.home] = true
	for tid in Towns.ids():
		var L := Gardens.list.filter(func(g): return int(g.town) == tid)
		var areas := L.map(func(g): return roundi(float(g.area)))
		areas.sort()
		var r := 0.0
		for g in L:
			r += Gardens.rate(float(g.area)) if str(g.home) != "" else 0.0
		print("Veg: town %d: %d families, %d gardens (%d cottages'), %d with nobody, %.1f crates a sunrise in summer, m2 %s" % [tid, (f.fams_by.get(tid, []) as Array).size(), L.size(), L.filter(func(g): return g.cottage).size(),
			L.filter(func(g): return str(g.home) == "").size(), r, areas])


func _cards() -> void:
	for kind in ["home", "nobody", "cottage"]:
		for g in Gardens.list:
			if (str(g.home) == "") == (kind == "nobody") and bool(g.cottage) == (kind == "cottage"):
				f.open_garden(g)
				var lines := []
				for c in f.picker_box.get_children():
					if str(c.name).begins_with("GardenLine") or c is HBoxContainer:
						for l in c.get_children():
							if l is Label:
								lines.append(l.text)
				say(f.picker.visible and lines.size() >= 2, "the card (%s): %s" % [kind, " | ".join(PackedStringArray(lines))])
				if str(g.home) != "":
					for h in f.plots.houses:
						if PlotField.house_id(h) == str(g.home):
							print("Veg: its house (%s): %s" % [h.get("use", "home"), str((f.card_tabs(h)["function"] as Array).map(func(x): return "%s: %s" % [x.label, x.words]))])
				f.close_picker()
				break


func _days(m) -> void:
	var step := float(Coin.cfg.rent.every_seconds) / float(QA.arg("steps", "240"))
	var sum := {}
	var longest := []
	var kinds := {}
	for d in int(QA.arg("days", "10")):
		var d0 := Coin.rent_days
		while Coin.rent_days == d0:
			var t0 := Time.get_ticks_usec()
			f._play_tick(step)
			longest.append((Time.get_ticks_usec() - t0) / 1000.0)
		if d < int(QA.arg("from", "3")):
			continue
		for tid in Towns.ids():
			var days: Array = Records.days.get(tid, [])
			for g in (days[-1].goods if not days.is_empty() else {}):
				if not NewTime.foods().has(g):
					continue
				var by: Dictionary = days[-1].goods[g].by
				for k in by:
					var key := "%d %s %s" % [tid, g, k]
					sum[key] = int(sum.get(key, 0)) + int(by[k])
				if g == Gardens.good():
					var into := 0
					var out := 0
					for k in by:
						if k in ["kept_in", "made", "route_in", "ship_in", "door"]:
							into += int(by[k])
						else:
							out += int(by[k])
					say(into == out, "day %d, town %d: vegetables in the records: %s" % [d, tid, str(by)]) if into != out or d == int(QA.arg("from", "3")) else null
			for fam in f.fams_by.get(tid, []):
				for need in ["food", "food2", "food3"]:
					if fam.needs.has(need):
						var a: Array = kinds.get_or_add("%d %s" % [tid, need], [0, 0])
						a[0] += 1 if bool(fam.needs[need].met) else 0
						a[1] += 1
	for tid in Towns.ids():
		var all := 0
		var line := []
		var veg := 0
		var rot := 0
		for g in NewTime.foods():
			var eaten := int(sum.get("%d %s eaten" % [tid, g], 0)) + int(sum.get("%d %s bought" % [tid, g], 0))
			all += eaten
			line.append("%s %d" % [g, eaten])
			if g == Gardens.good():
				veg = eaten
				rot = int(sum.get("%d %s spoiled" % [tid, g], 0))
		print("Veg share: town %d: vegetables are %.0f%% of the food eaten (%s; %d vegetables spoiled); families with food %s, 2 kinds %s, 3 kinds %s" % [tid, 100.0 * veg / maxf(1.0, all), ", ".join(PackedStringArray(line)), rot,
			_part(kinds, "%d food" % tid), _part(kinds, "%d food2" % tid), _part(kinds, "%d food3" % tid)])
	longest.sort()
	var ms := 0.0
	for t in longest:
		ms += t
	print("Veg ticks: %d, %.0f ms in all, half below %.2f, 99 of 100 below %.2f, the longest %.1f %.1f %.1f" % [longest.size(), ms, longest[longest.size() / 2], longest[longest.size() * 99 / 100], longest[-1], longest[-2], longest[-3]])


static func _part(kinds: Dictionary, k: String) -> String:
	return "%.0f%%" % (100.0 * kinds[k][0] / maxf(1.0, kinds[k][1])) if kinds.has(k) else "-"


## --out=<dir>: the biggest garden with its card, and a lemon stall with vegetables on it (PC renderer).
func _pictures(m) -> void:
	m.sun_follows = false
	m._set_time(10.5)
	f.refresh(false)
	var own := Gardens.list.filter(func(g): return str(g.home) != "")
	own.sort_custom(func(a, b): return a.area > b.area)
	for k in mini(2, own.size()):
		var g: Dictionary = own[k]
		for yaw in [30.0, 210.0]:
			QA.look(m, Vector3(g.at.x, g.y + 0.5, g.at.y), yaw, -38.0, 26.0)
			f.open_garden(g)
			await QA.snap(m, "%s/garden%d-%d.png" % [QA.arg("out", "."), k, int(yaw)], 20)
	f.close_picker()
	for s in f.services:
		if str(s.kind) == "lemon_stall" and int(s.get("town", 0)) == 0:
			for yaw in [20.0, 110.0, 200.0, 290.0]:
				QA.look(m, Vector3(s.at.x, f.walk_y(s.at) + 0.8, s.at.y), yaw, -22.0, 7.5)
				await QA.snap(m, "%s/stall-%d.png" % [QA.arg("out", "."), int(yaw)], 12)
			break
	print("Veg: pictures done")
