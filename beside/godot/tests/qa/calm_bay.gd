extends "res://tests/qa/bay.gd"
## BW1 part 2 (28 Dec 2026): the calm water behind a breakwall, in a saved town. A wall across the waves is drawn: the coloured water while drawing, how fast boats unload and the
## sea's own picture must all say the same, spot by spot; a boat tied up in there unloads faster and the pier's card says so; a second wall beside it; each deleted again: as
## before. And the same wall drawn along the waves makes no calm bay.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/calm_bay.gd
## Prints what failed, then "Calm bay: N checks, M failed".


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	PlotField.spread = false
	Play.ready()
	Play.cfg["autosave"] = false
	Engine.max_fps = 60
	Growth.speed = "slow"
	Breakwall.ready()
	Piers.ready()
	Calm.ready()
	await quiet()
	for t in Towns.books:
		Towns.book(int(t)).purse = 50000
		for k in ["stone", "wood"]:
			Towns.book(int(t)).stock[k] = 900
	await _calm()
	print("Calm bay: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(1 if bad > 0 else 0)


func _walls() -> int:
	return f.services.filter(func(s): return str(s.kind) == "breakwall").size()


## How much of the swell gets to a grid of spots round c.
func _shares(c: Vector2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for y in range(-70, 71, 5):
		for x in range(-70, 71, 5):
			out.append(f.calm_share(c + Vector2(x, y)))
	return out


## The picture on the screen beside the rule.
func _same(c: Vector2, what: String) -> void:
	var n := 0
	while (ShoreWaves._task >= 0 or n < 45) and n < 900:         # (main.gd looks every 20th frame whether something was built)
		await m.get_tree().process_frame
		n += 1
	var im: Image = ShoreWaves._now
	var lo: Vector2 = Calm.isles().lo
	var most := 0.0
	var other := 0
	var seen := 0
	for y in range(-90, 91, 4):
		for x in range(-90, 91, 4):
			var at := Island.to_map(c + Vector2(x + 0.5, y + 0.5), 1)
			if is_inf(at.x):
				continue
			var dot := (at - lo).floor() + lo + Vector2(0.5, 0.5) - at       # (the middle of the picture's dot)
			var rule: float = f.calm_share(c + Vector2(x + 0.5, y + 0.5) + dot)
			var pic := im.get_pixelv(Vector2i(at - lo)).g
			most = maxf(most, absf(rule - pic))
			other += 1 if absf(rule - pic) > 0.01 and Calm.band(rule) != Calm.band(pic) else 0
			seen += 1
	check(seen > 500 and most < 0.02 and other == 0, "%s: the sea is painted as the rule has it (%d spots, at most %.3f apart, %d in another band)" % [what, seen, most, other])


## The box "what is this": all its words.
func _card(s: Dictionary) -> String:
	f._fill_service_popup(s)
	var out := ""
	var todo: Array = [f.picker_box]
	while not todo.is_empty():
		var c = todo.pop_back()
		if c is Label:
			out += (c as Label).text + "\n"
		todo.append_array(c.get_children())
	f.close_picker()
	return out


func _calm() -> void:
	var to: Vector2 = Calm.isles().to
	var side := to.orthogonal()
	var no_ := {}
	var good := {}
	var tried := 0
	var all := []
	for by: float in [1.0, 0.8, 0.65, 0.5]:
		for P in _places():
			all.append([P[0], P[1], by])
	for P in all:
		var from: Vector2 = P[0]
		if f.calm_share(from + (P[1] as Vector2) * 12.0) < 0.85 or (P[1] as Vector2).dot(-to) < (0.25 if float(P[2]) > 0.6 else -0.2):
			continue                                                # the waves must come in there, on to a shore that faces them
		for hand: float in [1.0, -1.0]:
			var knee: Vector2 = from + (P[1] as Vector2) * 26.0 * P[2]
			var clicks := [from, knee, knee + side * hand * 42.0 * P[2]]
			var in_: Vector2 = knee + side * hand * 20.0 * P[2] + to * 11.0
			if clicks.slice(1).any(func(q): return PlotField.height(q.x, q.y) > -1.0) or PlotField.height(in_.x, in_.y) > -1.0:
				continue
			tried += 1
			if tried > 6000 or f.wall_start(from) == null:
				continue
			var why := str(f.wall_check(clicks, clicks))
			if why != "":
				no_[why] = int(no_.get(why, 0)) + 1
				continue
			good = {"clicks": clicks, "in": in_, "hand": hand}
			break
		if not good.is_empty():
			break
	check(not good.is_empty(), "a place for a wall across the waves (%d tried, %s)" % [tried, str(no_)])
	if good.is_empty():
		return
	var c: Vector2 = good["in"]
	print("Calm bay: a wall of %.0f m: %s, the bay round %s" % [Breakwall.length(good.clicks), str(good.clicks), str(c)])
	var bare_ := _shares(c)
	check(f.calm_at(c) == "open", "before: open water (%.2f)" % f.calm_share(c))
	await _same(c, "before")
	# the colour while drawing
	f.set_tool("place")
	f.place_kind = "breakwall"
	f.wall_pts = good.clicks.duplicate()
	f.wall_bent = [false, false]
	var t := cpu()
	f._wall_tint_make()
	print("Calm bay: the coloured water while drawing: %.0f ms, %d squares" % [cpu() - t, f.wall_tint.size()])
	var tint: Array = f.wall_tint.duplicate(true)
	f.set_tool("select")
	check(tint.any(func(e): return str(e[1]) == "calm"), "while it is drawn some water is coloured as calm")
	var walls := _walls()
	var why := _draw(good.clicks, [false, false])
	check(why == "" and _walls() == walls + 1, "it is built: " + why)
	await quiet()
	var W := _wall()
	check(f.calm_at(c) == "calm", "behind it the water is calm (%.2f)" % f.calm_share(c))
	check(_card(W).contains("Calm water behind it: boats there unload twice as fast"), "the wall's card says so")
	var off := 0
	for e in tint:
		off += 1 if f.calm_at(e[0]) != str(e[1]) and absf(f.calm_share(e[0]) - float(Calm.cfg.calm_below)) > 0.06 and absf(f.calm_share(e[0]) - float(Calm.cfg.half_below)) > 0.06 else 0
	check(off == 0, "what was coloured is what it became (%d of %d squares not)" % [off, tint.size()])
	var dock = f._dock_of(int(W.town))
	if dock != null and f.is_dock_card(dock):                    # (UI1: a card of its own; the water stands in its box "Here")
		var L := Piers.line_of(dock, f.dock_length() - Piers.head())
		f._fill_service_popup(dock)
		f.dock_box = "here"
		f.picker_box.get_node("DockCard")._here()
		await m.get_tree().process_frame
		var says: Array = m.get_tree().root.find_children("*", "Label", true, false).map(func(l): return str(l.text)).filter(func(t): return t.contains("water:"))
		f.dock_box = ""
		f.close_picker()
		check(says.has(Calm.words(f.calm_at((L.at as Vector2) + (L.dir as Vector2) * (float(L.len) + float(f.harbour_cfg().berths.off))))), "the dock's card says how calm its water is: %s" % str(says))
	check(f.calm_share(c - to * 40.0) > 0.85, "outside it the sea is as it was (%.2f)" % f.calm_share(c - to * 40.0))
	await _same(c, "with the wall")
	var one := _shares(c)
	# a pier in there, from the wall
	var mid: Vector2 = (good.clicks[1] as Vector2).lerp(good.clicks[2], 0.45)
	var plan: Dictionary = {}
	for part: float in [0.45, 0.6, 0.3, 0.8]:
		mid = (good.clicks[1] as Vector2).lerp(good.clicks[2], part)
		plan = f.pier_plan(mid, mid + to * 12.0)
		if str(plan.why) == "":
			break
	why = str(plan.why) if str(plan.why) != "" else str(f.place_pier(plan))
	check(why == "", "a pier from the wall into the calm water: " + why)
	if why == "":
		await quiet()
		var p: Dictionary = _piers()[-1]
		var words := _card(p)
		var D := Piers.line_of(p, f.dock_length() - Piers.head())
		var head: String = f.calm_at((D.at as Vector2) + (D.dir as Vector2) * (float(D.len) + float(f.harbour_cfg().berths.off)))      # (behind a short wall its head may stand out of the calm)
		print("Calm bay: the water at its head: %s" % head)
		check(words.contains(Calm.words(head)), "the pier's card says so: " + words.replace("\n", " / "))
		f.moorings().refresh()
		await quiet()
		var L := Piers.line_of(p, 0.0)
		var seen := 0
		for k in f.moorings().spots:
			var b: Dictionary = f.moorings().spots[k]
			if str(b.get("how", "")) == "deck" and Piers.dist(L, b.at) < 6.0:
				seen += 1
				check(f.calm_at(b.at) != "open", "%s is tied up in sheltered water there" % str(k))
				if str(k).begins_with("visit:"):
					for r in Routes.list:
						if "visit:%d" % int(r.id) == str(k):
							check(is_equal_approx(BoatsLive.unload_h(f, r), Calm.unload_h(f.calm_at(b.at))) or BoatsLive.unload_h(f, r) == 0.0, "and unloads as that water lets it: %.2f h" % BoatsLive.unload_h(f, r))
		print("Calm bay: %d boats have their place at that pier" % seen)
		check(f.remove_service(p.at, p), "the pier goes again")
		await quiet()
	# a second wall, on its own in the water beyond the mouth
	var tip: Vector2 = good.clicks[2]
	var second := [tip + side * float(good.hand) * 60.0 + to * 4.0, tip + side * float(good.hand) * 16.0 + to * 4.0]
	var spot2 := tip + side * float(good.hand) * 8.0 + to * 24.0
	var was2: float = f.calm_share(spot2)
	f.services.append({"kind": "breakwall", "at": second[0], "y": 0.0, "pts": second, "town": int(W.town), "level": 1})
	f._save_services()
	check(f.calm_share(spot2) < was2 - 0.05, "with a second wall beside it less swell comes through between them (%.2f, was %.2f)" % [f.calm_share(spot2), was2])
	await _same(c, "with two walls")
	f.services.pop_back()
	f._save_services()
	check(_shares(c) == one, "without the second: as with one")
	check(f.remove_service(W.at, W), "the wall can be deleted")
	await quiet()
	check(_walls() == walls and _shares(c) == bare_, "and then every spot is as before it")
	await _same(c, "with the wall gone")
	# the same length of wall along the waves
	var long: float = Breakwall.length(good.clicks)
	var from: Vector2 = good.clicks[0]
	var line := [from, from - to * long]
	f.services.append({"kind": "breakwall", "at": line[0], "y": 0.0, "pts": line, "town": int(W.town), "level": 1})
	f._save_services()
	var calm_ := 0
	for d: float in [8.0, 12.0, 20.0]:
		for u: float in [12.0, 25.0, 40.0]:
			for h: float in [1.0, -1.0]:
				var q: Vector2 = from - to * u + side * h * d
				if PlotField.height(q.x, q.y) < -0.5:
					calm_ += 1 if f.calm_at(q) == "calm" else 0
	check(f.wall_calm(f.services.back()) != "calm", "and its card does not say so: " + f.wall_calm(f.services.back()))
	check(calm_ == 0, "the same wall along the waves: no calm water beside it (%d spots)" % calm_)
	f.services.pop_back()
	f._save_services()
	# what a question costs
	f._calm_sig = ""
	t = cpu()
	for i in 200:
		f.calm_at(c + Vector2(i % 20, i / 20) * 4.0)
	print("Calm bay: 200 spots asked for the first time: %.0f ms" % (cpu() - t))
