extends "res://tests/qa/gaps.gd"
const Decor := preload("res://scripts/decor.gd")
## FLAT1: the flat cobbles in a real town: the fourth picture, one level floor, a decoration on it, Ctrl+Z, another filling and back, his own stairs down onto it.
##   --play --plotdraw --askplots --qa=res://tests/qa/flat_cobbles.gd --qasave=late [--gaps=10] [--out=folder: pictures]


func press(g: Dictionary, what: String) -> Dictionary:
	G.close()
	G.open(g)
	G.choose(what)
	f.finish_steps()
	await frames(3)
	return G.Fills.made[-1] if not G.Fills.made.is_empty() else {}


func run(m_) -> void:
	m = m_
	f = m.field
	P = m.play("play_test")
	print("Gaps: started, %d houses" % f.plots.houses.size())
	await frames(12)
	m.get_viewport().disable_3d = true                          # (painted only for a picture)
	PlotField.spread = false
	Play.ready()
	Play.cfg["autosave"] = false
	f.finish_steps()
	await frames(6)
	for t in Towns.books:
		Towns.book(int(t)).purse = 9000
		Towns.book(int(t)).stock["stone"] = 900
	f.set_tool("gaps")
	G = f.gaps()
	var most := float(G.Fills.cfg.ground.one_level)
	var falls := []
	var steep := 0
	var level := 0
	var tried := 0
	var stood := 0
	var kept := {}
	for g in find(int(QA.arg("gaps", "10"))):
		if str(g.why) != "":
			continue
		tried += 1
		G.close()
		G.ground.forget()
		var g2: Dictionary = G.ground.look(spot(g), 1.0e6)
		if not g2.has("poly"):
			continue
		G.ground.plan(g2)
		var ids: Array = G.offers(float(g2.area), g2.at, bool(g2.get("shore", false)))
		G.open(g2)
		var pics: Array = f.game_ui.get_node("GapPanel").find_children("Fill_*", "Button", true, false)
		say(ids[-1] == "flat" and ids.count("flat") == 1 and pics.size() == ids.size() and str(pics[-1].name) == "Fill_flat", "%d pictures, flat last" % pics.size())
		falls.append(snappedf(float(g2.level.fall), 0.01))
		var n: int = G.Fills.made.size()
		if str(g2.level.why) != "":
			steep += 1
			say(pics[-1].disabled and float(g2.level.fall) > most, "too steep: " + pics[-1].tooltip_text.replace("\n", ": "))
			G.close()
			continue
		var own: Dictionary = await press(g2, "flat")
		if G.Fills.made.size() != n + 1:
			say(false, "not built: %s" % f.note)
			continue
		var at := spot(own)
		var same := true
		for q in G.Ground._edge_points(own.floors[0].poly, 1.0):
			var p: Vector2 = q[0] - q[1] * 0.5
			if Geometry2D.is_point_in_polygon(p, own.floors[0].poly) and absf(f.walk_y(p) - float(own.floors[0].y)) > 0.03:
				same = false
		say(own.floors.size() == 1 and own.steps.is_empty() and own.things.is_empty() and same, "%.0f m2, falling %.2f m: one level floor, nothing on it" % [own.area, falls[-1]])
		level += 1 if not own.open.is_empty() else 0
		var D = f.decor() if f.has_method("decor") else null
		if D != null:
			f._hover = at
			f._hover_ok = true
			f._ray = [Vector3(at.x, 60, at.y), Vector3.DOWN]
			f.set_tool("decor")
			D.kind = QA.arg("kind", Decor.cfg.kinds.keys().filter(func(k): return str(Decor.kind(k).get("how", "")) == "ground")[0])
			var e: Dictionary = D.make()
			if str(e.why) == "":
				stood += 1
				var c: int = Decor.made.size()
				D.click()
				f.finish_steps()
				await frames(3)
				say(Decor.made.size() == c + 1 and G.Fills.made.has(own) and absf(f.walk_y(Decor.made[-1].at) - float(own.floors[0].y)) < 0.03, "a %s stands on its cobbles" % D.kind)
			else:
				print("Gaps: no decoration there: ", e.why)
			f.set_tool("gaps")
		if kept.is_empty() or falls[-1] > float(kept.fall):
			kept = {"own": own, "fall": falls[-1]}
	falls.sort()
	print("Gaps: how much they fall: ", falls)
	print("Gaps: %d tried, %d too steep, %d with a level way in, %d with a decoration" % [tried, steep, level, stood])
	if not kept.is_empty():
		var own: Dictionary = kept.own
		var at := spot(own)
		if QA.arg("out") != "":
			for v in [[14.0, 0.7], [22.0, 2.6]]:
				f.set_tool("select")
				await P._in_look(at, v[0])
				m.get_viewport().disable_3d = false
				await QA.snap(m, "%s/flat_%d.jpg" % [QA.arg("out"), int(v[0])], 3)
				m.get_viewport().disable_3d = true
		var other := "pots" if float(own.area) <= float(G.Fills.cfg.small_most) else "court"
		var n: int = G.Fills.made.size()
		var c: Dictionary = await press(own, other)
		say(c.fill == other and G.Fills.made.size() == n, "from flat to %s: %d floors" % [other, c.floors.size()])
		var b: Dictionary = await press(c, "flat")
		say(b.fill == "flat" and b.floors.size() == 1 and absf(float(b.floors[0].y) - float(own.floors[0].y)) < 0.25 and absf(Suits.size_of(b.floors[0].poly) - Suits.size_of(own.floors[0].poly)) < 2.0, "and back: one floor again (%s: %s)" % [b.fill, f.note])
		G.take_back()
		f.finish_steps()
		var again: Array = G.Fills.made.filter(func(o): return o.fill == other and (o.at as Vector2).distance_to(c.at) < 0.1)      # (not by the point: where a court has steps there is no floor)
		print("Gaps: after Ctrl+Z: %d fillings of %d, at the point: '%s'; %d floors, %d steps" % [G.Fills.made.size(), n, G.Fills.at(at).get("fill", ""), c.floors.size(), c.steps.size()])
		say(again.size() == 1 and G.Fills.made.size() == n, "Ctrl+Z: %s again" % other)
		if not again.is_empty():
			G.remove(again[0])
		f.finish_steps()
		say(G.Fills.made.size() == n - 1 and G.Fills.at(at).is_empty(), "taken away")
	await stairs()
	print("Gaps: flat cobbles: %d wrong" % bad)
	m.get_tree().quit()


## His own stairs from the edge of a road down onto flat cobbles.
func stairs() -> void:
	f.set_tool("stairs")
	var why := {}
	for own in G.Fills.made.filter(func(o): return o.fill == "flat"):
		for q in G.Ground._edge_points(own.floors[0].poly, 0.7):
			f._hover = q[0] + q[1] * 0.4
			f._hover_ok = true
			f._ray = [Vector3(f._hover.x, 60, f._hover.y), Vector3.DOWN]
			var L: Dictionary = f.stairs().look()
			var w := "none" if L.is_empty() else str(L.get("why", "ok"))
			why[w] = int(why.get(w, 0)) + 1
			if w != "ok" or L.has("own") or absf(float(L.low) - float(own.floors[0].y)) > 0.3 or not G.Ground.over(own.floors, f.stairs().Own.strip(L.top, L.way, L.long, L.half), 0.25):
				continue
			var n: int = f.stairs().Own.made.size()
			f.stairs().Works.cfg()["secs"] = 0.0                      # (finished at once)
			f.stairs().build(L)
			f.finish_steps()
			await frames(4)
			G.tidy()
			var foot: Vector2 = L.top + L.way * (float(L.long) + 0.2)
			say(f.stairs().Own.made.size() == n + 1 and G.Fills.made.has(own), "stairs down onto the cobbles, and both stand (%s)" % f.note)
			say(absf(f.walk_y(foot) - float(own.floors[0].y)) < 0.1, "their foot meets the cobbles: %.2f and %.2f" % [f.walk_y(foot), own.floors[0].y])
			if QA.arg("out") != "":
				f.set_tool("select")
				await P._in_look(foot, 12.0)
				m.get_viewport().disable_3d = false
				await QA.snap(m, "%s/flat_stairs.jpg" % QA.arg("out"), 3)
			var mid: Vector2 = L.top + L.way * float(L.long) * 0.5
			say(f.walk_y(mid) > float(own.floors[0].y) + 0.1, "people walk on the steps: %.2f half way" % f.walk_y(mid))
			G.Fills.from_save(JSON.parse_string(JSON.stringify(G.Fills.to_save())))
			f.refresh(false)
			f.finish_steps()
			say(not G.Fills.at(foot).is_empty() and f.stairs().Own.made.size() == n + 1, "loaded again, both are there")
			return
	print("Gaps: no place for stairs at these: ", why)
