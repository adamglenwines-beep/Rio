extends "res://tests/qa/own_plots.gd"
## GOAT1 (30 Dec 2026): a goat pen in a real town, built with four clicks as Adam does it: on steep ground the other three refuse, a family makes cheese, the town eats it, no goat is in a wall.
##   --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/goats.gd        lines begin with "Plots4" or "Goats", the last one counts what was wrong
##   --save=<slot>: saved at the end; then --qasave=<slot> --loaded: is all of it there after a load?      --days=5: how long the town lives with it
##   --out=<dir>: pictures too (PC renderer): from the usual height, near, at noon, at night, the tool in hand. --all: of every pen, not only the first. --looks: only the pictures, no day of goats watched before; --pen=1: with --loaded, of which pen      --tries=N places looked at


func goats_view() -> Node3D:
	return m.get_tree().root.find_children("Goats", "Node3D", true, false)[0]


func run(m_) -> void:
	m = m_
	f = m.field
	O = f.own_plots()
	R = O.rules
	Growth.speed = "paused"
	await frames(20)
	var out := QA.arg("out", "")
	m.get_viewport().disable_3d = true
	f.finish_steps()
	await frames(6)
	if QA.has("loaded"):
		for s in Goats.list:
			await stands(s, "loaded")
		say(not Goats.list.is_empty(), "loaded: %d pens" % Goats.list.size())
		say(f.plots.houses.any(func(h): return str(h.get("use", "")) == "cheesemaker"), "loaded: the cheesemaker's house is one still")
		if not QA.has("looks"):
			await hours(Goats.list[0])
		if out != "":
			await looks(Goats.list[int(QA.arg("pen", "0"))], out)
		print("Goats done, %d wrong" % bad)
		m.get_tree().quit(1 if bad > 0 else 0)
		return
	if QA.has("land"):                                          # (empty country with lanes along the hill: steeper than any town)
		await country()
	if QA.has("many"):
		many()
		print("Goats done, %d wrong" % bad)
		m.get_tree().quit(1 if bad > 0 else 0)
		return
	rich()
	var tries := int(QA.arg("tries", "700"))
	var built := []
	var stall: Array = f.services.filter(func(q): return str(q.kind) == "bread_stall")
	for S: Array in [[21.0, 23.0, 0.8, "large"], [16.0, 19.0, 0.72, "steep"], [11.0, 13.0, 0.5, "small"]]:
		var L := find("goat_pen", S[0], S[1], tries, 5 + built.size()).filter(func(G): return (G.lane < 1.0 or S[3] == "steep") and (S[3] != "large" or stall.any(func(q): return (q.at as Vector2).distance_to(G.at) < 220.0)) and f.plots.houses.any(func(h): return (h.m as Vector2).distance_to(G.at) < (60.0 if S[3] != "steep" else 150.0)) and not built.any(func(b): return Suits.meet(b.own_plot.poly, G.poly)))
		if L.is_empty() or QA.has("land"):
			L = find("goat_pen", S[0], S[1], tries, 5 + built.size()).filter(func(G): return not built.any(func(b): return Suits.meet(b.own_plot.poly, G.poly)))
			print("Goats: %s: anywhere, then" % S[3])
		L.sort_custom(func(a, b): return a.fall < b.fall)
		if S[3] == "steep":                                          # where the other three find it too steep
			var few := []                                             # (every one of them asked three more times takes a minute: forty of them, from all over)
			for k in range(0, L.size(), maxi(1, L.size() / 40)):
				few.append(L[k])
			L = few
			var only := L.filter(func(G): return ["store_house", "chapel", "cistern"].all(func(k): return str(R.plan(k, G.C).why) == "steep"))
			print("Goats: %d of %d places are too steep for the other three" % [only.size(), L.size()])
			if not only.is_empty() or QA.has("land"):
				L = only
		if L.is_empty():
			say(false, "no place for a %s pen" % S[3])
			continue
		var s := await build(L, int((L.size() - 1) * float(S[2])), S[3], out if built.is_empty() else "")
		if not s.is_empty():
			built.append(s)
	f.set_tool("select")
	f.refresh(false)
	f.finish_steps()
	await frames(10)
	for s in built:
		await stands(s, "built")
		if not QA.has("looks"):
			await hours(s)
	if (out != "" or QA.has("land")) and QA.arg("save") != "":
		SaveGame.save(f, QA.arg("save"))
	if not built.is_empty() and out == "" and not QA.has("land"):
		await cheese(built)
		if QA.arg("save") != "":
			SaveGame.save(f, QA.arg("save"))
			print("Goats: saved as %s: %s" % [QA.arg("save"), SaveGame.last_note])
		var s: Dictionary = built[-1]                                 # deleted: all of it goes
		var had: int = O.Fills.made.size()
		var n: int = f.services.size()
		var i: int = f.services.find(s)
		if i < 0:
			for k in f.services.size():
				if (f.services[k].at as Vector2).distance_to(s.at) < 0.1:
					i = k
		f.remove_service(s.at, f.services[i])
		f.finish_steps()
		await frames(30)
		say(f.services.size() == n - 1 and O.Fills.made.size() == had - 1 and goats_view().pens.size() <= built.size() - 1, "deleted: the pen, its ground and its goats are gone")
	for s in built:
		if out != "":
			await looks(s, out + "/" + str(built.find(s)))
			if not QA.has("all"):
				break
	print("Goats done, %d wrong" % bad)
	m.get_tree().quit(1 if bad > 0 else 0)


## Many plans, none of them built: can the goats of each get in at the gate and home to the shed, and is nobody in a wall during a day?
func many() -> void:
	var n := 0
	var no := []
	var out := 0
	var never := 0
	for S: Array in [[11.0, 11.0], [12.0, 16.0], [17.0, 20.0], [22.0, 23.0], [14.0, 26.0]]:
		var L := find("goat_pen", S[0], S[1], 900, 40 + int(S[1]))
		for k in range(0, L.size(), maxi(1, L.size() / 30)):
			var G: Dictionary = L[k]
			var pen := GoatsView.laid_out(G, PackedVector2Array(G.poly), G.at, float(G.yaw), [G.gate.at, G.gate.out, float(G.gate.half)])
			var H := GoatHerd.new(pen, int(G.goats), 3 + k, func(p: Vector2) -> float: return PlotField.height(p.x, p.y))
			n += 1
			if H.hop.is_empty() or H._way(H.gate_in(), H.hop[0]).is_empty():
				var by := {}
				for z in 40:
					for x in 40:
						var q := H._box.position + H._box.size * Vector2(x + 0.5, z + 0.5) / 40.0
						if not Geometry2D.is_point_in_polygon(q, H.poly):
							continue
						var a := maxf(absf(H.height(q) - H.height(q + Vector2(0.4, 0))), absf(H.height(q) - H.height(q + Vector2(0, 0.4)))) / 0.4
						var w := "rock" if Terraces.on_rock(q) else ("steep" if a > 1.7 and not H.on_floor(q) else ("open" if H.open_at(q, 0.34) else "shut"))
						by[w] = int(by.get(w, 0)) + 1
				print("Goats: ", by, " gate open ", H.open_at(H.gate_in(), 0.34), " net ", H._net.size(), " links ", H._links.values().count(true), " of ", H._links.size())
				var a0 := H.gate_in()
				print("Goats: from: again %d pieces, round %d pieces, links now %d, reach %.2f, hops tried %s" % [H._way(a0, H.hop[0]).size() if not H.hop.is_empty() else -1, H._round(a0, H.hop[0]).size() if not H.hop.is_empty() else -1, H._links.size(), minf(2.4, maxf(1.1, H._box.size.length() / 12.0)) * 1.7, str(H._net.size())])
				var row := []
				for q in H._net:
					if a0.distance_to(q) < 4.0:
						var t := []
						for i in range(1, 11):
							var p := a0.lerp(q, i / 10.0)
							t.append("%.2f%s" % [H.height(p), "" if H.open_at(p, 0.34) else "x"])
						row.append("%.2f %s" % [a0.distance_to(q), H.clear(a0, q)])
				print("Goats: from %.2f, on the floor %s, floor %.2f: %s" % [H.height(a0), H.on_floor(a0), H.floor_.y, str(row) + (" to the hop %.2f m; clear out there %s; near it %s" % [a0.distance_to(H.hop[0]), H.open_at(H.hop[0], 0.34), str(Array(H._net).filter(func(q): return q.distance_to(H.hop[0]) < 2.5).map(func(q): return [snappedf(q.distance_to(H.hop[0]), 0.01), H.clear(q, H.hop[0])]))] if not H.hop.is_empty() else "")])
				no.append("%d m2 at %s, goats %d, hop %s" % [G.area, str((G.at as Vector2).round()), G.goats, str(H.hop)])
			H.settle(15.0)
			var hour := 15.0
			for i in 2600:                                           # until ten in the evening
				H.step(0.1, hour, 1.0)
				hour += 0.0027
				if i % 20 == 0:
					out += H.faults().size()
			never += H.goats.filter(func(g): return not g.has("in")).size()
	say(no.size() * 50 <= n, "%d plans: the goats find no way from the gate to the shed in %d" % [n, no.size()])
	for w in no.slice(0, 8):
		print("Goats: no way: ", w)
	say(out == 0, "nobody in a wall or outside in any of them (%d)" % out)
	print("Goats: %d goats are not in the shed at ten in the evening" % never)


func build(L: Array, from: int, name: String, out: String) -> Dictionary:
	tool("goat_pen")
	if out != "":
		await in_hand(L[from], out + "/tool.png")
	for g in [L[from]] + L:
		var b0: Dictionary = Towns.book(int(g.town))
		var had := [int(b0.purse), int(b0.stock.get("stone", 0)), f.services.size()]
		clicks(g.C.slice(0, 3))
		f._hover = g.C[3].p
		f._update_ghost()
		O.finish()
		var G: Dictionary = O.now
		var all: Dictionary = O.price(G) if G.get("why", "x") == "" else {}
		f._click()
		if f.services.size() == had[2] + 1:
			var s: Dictionary = f.services[-1]
			g["fall"] = float(g.fall)
			say(had[0] - int(b0.purse) == int(all.coin) and had[1] - int(b0.stock.get("stone", 0)) == int(all.get("stone", 0)), "%s: paid %s (gone %d coin, %d stone); %s, %d goats" % [name, str(all), had[0] - int(b0.purse), had[1] - int(b0.stock.get("stone", 0)), words(g), Goats.goats_of(s)])
			f.finish_steps()
			await frames(3)
			f.finish_steps()
			return s
		print("Goats: not here: %s" % O.refused)
		O.again()
	say(false, "%s: four clicks built nothing" % name)
	return {}


func stands(s: Dictionary, about: String) -> void:
	right("goat_pen", s, about)
	var m_: Dictionary = O.OwnPlot.of(s)
	var P := PackedVector2Array(s.own_plot.poly)
	say(m_.has("ring") and Goats.list.any(func(q): return is_same(q, s) or (q.at as Vector2).distance_to(s.at) < 0.05), "%s: it has its wall and is known as a pen" % about)
	# no house stands in it
	say(f.plots.houses.all(func(h): return h.kind == "annex" or not Suits.meet(PackedVector2Array(h.poly), Geometry2D.offset_polygon(P, -0.1)[0])), "%s: no house on its ground" % about)


## A day of its goats, on the ground as it really is: every tenth of a second, 40 minutes.
func hours(s: Dictionary) -> void:
	var pen := GoatsView.facts(s)
	var H := GoatHerd.new(pen, Goats.goats_of(s), 77, func(p: Vector2) -> float: return PlotField.height(p.x, p.y))
	H.settle(7.5)
	var wrong := 0
	var first := ""
	var jump := 0.0
	var hour := 7.5
	var by := {}
	var air := 0.0
	for i in 14400:
		var was := H.goats.map(func(g): return Vector3(g.at.x, g.y, g.at.y))
		H.step(0.1, hour, 1.0)
		hour = fposmod(hour + 0.00125, 24.0)
		for k in H.goats.size():
			var g: Dictionary = H.goats[k]
			jump = maxf(jump, (was[k] as Vector3).distance_to(Vector3(g.at.x, g.y, g.at.y)))
			by[g.does] = int(by.get(g.does, 0)) + 1
			if g.does != "go" and not g.has("on"):
				air = maxf(air, absf(float(g.y) - PlotField.height(g.at.x, g.at.y)))
		if i % 7 == 0:
			for w in H.faults():
				wrong += 1
				if first == "":
					first = "%s at %.2f h, %s" % [str(w), hour, str(H.goats[w[0]].does)]
	var all := 0
	for k in by:
		all += int(by[k])
	print("Goats: %d of them: hop %s, rocks %d; %s" % [H.goats.size(), "yes" if not H.hop.is_empty() else "NONE", pen.rocks.size(), str(by.keys().map(func(k): return "%s %d%%" % [k, by[k] * 100 / all]))])
	var bad_ways := 0
	if not H.hop.is_empty():
		for g in H.goats:
			bad_ways += int(H._way(H.gate_in(), H.hop[0]).is_empty())
	print("Goats: from the gate to the hop %s; from the hop to the door %s; the hop is %.2f m high" % ["yes" if bad_ways == 0 else "NO WAY", "yes" if not H.hop.is_empty() and H.clear(H.hop[1], H._front(0)) else "NO WAY", absf(H.height(H.hop[0]) - H.height(H.hop[1])) if not H.hop.is_empty() else -1.0])
	say(int(by.get("night", 0)) * 100 / all > 20, "they are in the shed at night (%d%% of the day)" % (int(by.get("night", 0)) * 100 / all))
	var in_rock := H.goats.filter(func(g): return Terraces.on_rock(g.at)).size()
	say(in_rock == 0, "none stands in a cliff's rock (%d)" % in_rock)
	say(wrong == 0, "18 hours: no goat in a wall or outside (%d) %s" % [wrong, first])
	say(jump < 0.5 and air < 0.06, "none jumps from place to place (%.2f m in a tenth of a second at most), all stand on the ground (%.2f m off)" % [jump, air])
	await frames(1)


## A family takes it up, and the town lives with it.
func cheese(built: Array) -> void:
	var by := built.duplicate()                                  # (the largest that has a home near)
	by.sort_custom(func(a, b): return Goats.goats_of(a) > Goats.goats_of(b))
	by = by.filter(func(q): return f.plots.houses.any(func(h): return h.kind != "annex" and (h.m as Vector2).distance_to(q.at) < 55.0))
	var s: Dictionary = by[0]
	var tid := int(s.town)
	var near: Array = f.plots.houses.filter(func(h): return h.kind != "annex" and f.home_n(f.house_id(h)) > 0 if f.has_method("home_n") else h.kind != "annex" and int(Play.homes.get(f.house_id(h), 0)) > 0)
	near.sort_custom(func(a, b): return (a.m as Vector2).distance_to(Goats.middle(s)) < (b.m as Vector2).distance_to(Goats.middle(s)))
	say(not near.is_empty(), "%d lived-in houses; the nearest %.0f m from the pen" % [near.size(), (near[0].m as Vector2).distance_to(Goats.middle(s)) if not near.is_empty() else -1.0])
	var made := 0
	for h in near.slice(0, 3):
		say(Uses.can(h, "cheesemaker") == "", "a house near can be a cheesemaker's: '%s'" % Uses.can(h, "cheesemaker"))
		f.picked = h.m
		f.choose_function("cheesemaker")
		f.finish_steps()
	f.refresh(false)
	f.finish_steps()
	var w: Dictionary = f.trade_by.get(tid, f.trade)
	print("Goats: the day's sum: %s; why: %s" % [str(w.goods.get("cheese", {})), str(w.why.filter(func(y): return str(y.get("good", "")) == "cheese").map(func(y): return y.words))])
	made = int(w.goods.get("cheese", {}).get("caught", 0))
	say(made > 0, "%d cheese a day" % made)
	Growth.speed = "fastest"
	var last := int(Records.today) + int(QA.arg("days", "4"))
	var ate := {}
	var hungry := 0
	var day := int(Records.today)
	while int(Records.today) < last:
		await m.get_tree().process_frame
		var T: Dictionary = LiveFish.towns.get(tid, {})
		for fam in T.get("ate_log", {}):
			if not (T.ate_log[fam] as Array).is_empty() and str(T.ate_log[fam][-1]) == "cheese":
				ate["%s %d" % [fam, int(Records.today)]] = true
		if int(Records.today) != day:
			day = int(Records.today)
			print("Goats: landings of cheese: ", T.get("plan", {}).get("landings", []).filter(func(q): return str(q.get("good", "")) == "cheese").map(func(q): return [q.house, q.get("n"), q.get("hour"), q.get("to"), q.get("own"), q.get("gave"), q.get("landed")]))
			var kept := 0
			for fam in T.get("larder", {}):
				kept += int((T.larder[fam] as Array).any(func(q): return int(q[0]) > 0 and LiveFish.food_of(q) == "cheese"))
			print("Goats: families with cheese at home: %d" % kept)
			hungry = (T.get("hungry", {}) as Dictionary).size()
			print("Goats: day %d: cheese eaten so far %d times by families; hungry %d; store %s" % [day, ate.size(), hungry, str(Towns.book(tid).stock.get("cheese", 0))])
	Growth.speed = "paused"
	f.finish_steps()
	say(ate.size() > 0, "the town eats it: %d times in %s days, by %d families" % [ate.size(), QA.arg("days", "4"), ate.keys().map(func(k): return str(k).get_slice(" ", 0)).reduce(func(a, x): return a if x in a else a + [x], []).size()])
	var g: Array = f.gatherers(tid)
	print("Goats: who walks to work: %d, one of them to the pen: %s" % [g.size(), str(g.any(func(e): return Goats.list.any(func(q): return Geometry2D.is_point_in_polygon(e.spot, PackedVector2Array(q.own_plot.poly)))))])


## Pictures of one pen.
func looks(s: Dictionary, name: String) -> void:
	m.get_viewport().disable_3d = false
	f._hover_ok = false
	f.set_tool("select")
	var P := PackedVector2Array(s.own_plot.poly)
	var mid := Quay.box_of(P).get_center()
	var o: Vector2 = s.own_plot.gate[1]
	var yaw := rad_to_deg(atan2(o.x, o.y))
	var big := sqrt(float(s.own_plot.area))
	var y := PlotField.height(mid.x, mid.y)
	for V: Array in [["day", 10.0, 24.0, 38.0, 1.55, 12.0], ["near", 10.6, -28.0, 20.0, 0.85, 4.0], ["noon", 13.0, 62.0, 30.0, 1.1, 6.0], ["night", 21.0, 12.0, 24.0, 0.95, 5.0], ["high", 10.0, 24.0, 48.0, 3.4, 20.0]]:
		if QA.has("few") and V[0] != "day":
			break
		m.sun_follows = V[0] == "night"
		QA.prep(m, float(V[1]))
		var day: Dictionary = Coin.cfg.day                           # (the goats go by the game's own clock)
		var part := (float(V[1]) - float(day.dawn_hour)) / (float(day.dusk_hour) - float(day.dawn_hour))
		Coin.clock = float(Coin.cfg.rent.every_seconds) * (part * float(day.night_from) if part < 1.0 else 0.93)
		m._set_time(float(V[1]))
		goats_view().clear()
		QA.look(m, Vector3(mid.x, y + 0.8, mid.y), yaw + float(V[2]), -float(V[3]), float(V[5]) + big * float(V[4]))
		Growth.speed = "normal" if Play.cfg.arrivals.speeds.has("normal") else "slow"
		await frames(12)
		Growth.speed = "paused"
		await QA.snap(m, "%s-%s.jpg" % [name, V[0]])
		if V[0] in ["day", "noon"]:                                  # and one of them close by, where most of them are
			var G: Array = goats_view().pens.values().filter(func(q): return (q.s.at as Vector2).distance_to(s.at) < 0.1)[0].herd.goats
			var best: Dictionary = G[0]
			var most := -1
			for g in G:
				var n: int = G.filter(func(h): return (h.at as Vector2).distance_to(g.at) < 5.0 and not h.has("in")).size()
				if n > most and not g.has("in"):
					most = n
					best = g
			QA.look(m, Vector3(best.at.x, float(best.y) + 0.45, best.at.y), rad_to_deg(float(best.yaw)) + 70.0, -16.0, 5.5)
			await frames(4)
			await QA.snap(m, "%s-%s-close.jpg" % [name, V[0]])
		print("Goats: picture %s; their movements %.3f ms a picture, %d goats in the shed" % [V[0], goats_view().us / 1000.0, goats_view().pens.values().map(func(q): return q.herd.goats.filter(func(g): return g.has("in")).size()).reduce(func(a, b): return a + b, 0)])
	m.get_viewport().disable_3d = true
