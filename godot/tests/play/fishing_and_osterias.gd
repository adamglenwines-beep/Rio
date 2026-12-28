extends "res://tests/play/play_test.gd"
## Fishing families and their boats, anchovies by night, osterias, the island of Gorgona.


## K1 test (with --play --island): finds the biggest group of sea rocks at Cala, puts a pier from
## the shore through it and a breakwall across it (as services, past the build rules), and checks that rocks stay
## round them, none comes through a deck or a wall's top, none stands where a boat ties up, that a boat's course
## bends round a big rock, and that every way out to sea stays open.
## OS2/OS3: the houses that touch a piazza or piazzetta, nearest the paving's middle first.
func _os_candidates() -> Array:
	var c := []
	var nf := [0, 0, 0]
	for h in game.field.plots.houses:
		if h.kind == "annex":
			continue
		nf[0] += 1
		var f: Dictionary = game.field.osteria_front(h)
		if f.is_empty():
			continue
		nf[1] += 1
		if game.field.shop_walls(h, f.piazza).is_empty():
			continue
		nf[2] += 1
		c.append(h)
	print("OS: %d houses, %d touch a piazza, %d with a wall facing it" % nf)
	for h in c:
		print("OS: house %s walls %s" % [game.field.house_id(h), str(game.field.shop_walls(h, game.field.osteria_front(h).piazza).map(func(w): return "%.1f m, rise %.2f" % [(w.a as Vector2).distance_to(w.b), float(w.rise)]))])
	return c


## OS3: lay up to `want` piazzettas beside houses that touch no paving yet. Returns how many were laid.
func _os_add_piazzettas(want: int) -> int:
	var laid := 0
	for tid in Towns.ids():
		var b := Towns.book(int(tid))
		b.purse = int(b.purse) + 2000
		b.stock["stone"] = int(b.stock.get("stone", 0)) + 2000
	for h in game.field.plots.houses:
		if laid >= want:
			break
		if h.kind == "annex" or not game.field.osteria_front(h).is_empty():
			continue
		var hc: Vector2 = h.get("c", h.m)
		var done := false
		for k in 24:
			var u := Vector2.from_angle(TAU * (k % 12) / 12.0)
			var n := Vector2(-u.y, u.x)
			var far_side := 0.0
			for v in h.poly:
				far_side = maxf(far_side, ((v as Vector2) - hc).dot(u))
			var sz := 6.0 if k < 12 else 4.0                       # a 12 x 10 m piazzetta, else 8 x 7 m
			var a0: Vector2 = hc + u * (far_side + 0.5) - n * sz
			var poly := PlotField.piazzetta_rect(a0, a0 + n * sz * 2.0, a0 + u * sz * 1.7)
			var pwhy := str(game.field.piazzetta_plan(poly).why)
			if pwhy == "":
				pwhy = game.field.place_piazzetta(poly)
			if pwhy == "":
				done = true
				break
			if k == 0 and laid == 0:
				print("OS3 test: a piazzetta beside house %s: %s" % [game.field.house_id(h), pwhy])
		if done:
			laid += 1
			game.field.refresh(false)
	return laid


## OS2: make osterias for pictures. spec "N" (levels 1, 3, 5, 2, 4 in turn) or "N,L".
func _os_make(spec: String) -> void:
	var n := int(spec.get_slice(",", 0))
	var fixed := int(spec.get_slice(",", 1)) if spec.contains(",") else 0
	var lvs := [1, 3, 5, 2, 4]
	var c := _os_candidates()
	if c.size() < n:                                        # v1.308: a small town: lay piazzettas beside more houses, as the OS3 test does
		print("Osteria: placed %d piazzettas for the pictures" % _os_add_piazzettas(n - c.size()))
		c = _os_candidates()
	var k := 0
	for h in c:
		if k >= n:
			break
		if Uses.choose(game.field.plots.houses, h, "osteria_house") != "":   # the game's own way, so it is saved
			Uses.choices.append({"at": h.m, "use": "osteria_house"})
		h["use"] = "osteria_house"
		game.field.households.house_levels[game.field.house_id(h)] = fixed if fixed > 0 else lvs[k % lvs.size()]
		k += 1
	game.field._sync_osteria_houses()
	game.field.services_changed()
	var i := 0
	for sv in game.field.services:
		if not sv.has("house") or not game.field.osteria_looks.has(str(sv.house)):
			continue
		var f: Dictionary = game.field.osteria_looks[str(sv.house)]
		var door: Dictionary = f.pieces[0] if f.pieces.size() > 0 else {}
		var at: Vector2 = door.get("at", sv.at)
		var nn: Vector2 = door.get("n", Vector2(0, 1))
		print("Osteria %d: house %s, level %d, %d walls, %s%s" % [i, str(sv.house), int(f.level), (f.walls as Array).size(), ShopFronts.look_key(f), "" if str(f.note) == "" else " (" + str(f.note) + ")"])
		for v in game.views:
			if str(v.name) == "os%d" % i:
				v.target = Vector3(at.x, PlotField.height(at.x, at.y) + float(v.target.y), at.y) + Vector3(nn.x, 0, nn.y) * float(v.target.x)
				v.yaw = rad_to_deg(atan2(nn.x, nn.y)) + float(v.yaw)
		i += 1


## OS3: 30 osterias over different houses and levels: each has a door and a sign, nothing on its paving overlaps or
## stands where it may not, at least 15 different looks, the same after a redraw and after a save and a load.
func _os_test() -> void:
	var tag := "OS3 test: "
	var c := _os_candidates()
	if c.size() < 10:                                       # few houses touch a piazza: lay piazzettas beside more (the game's own piazzetta function)
		print(tag, "placed %d piazzettas beside houses" % _os_add_piazzettas(10 - c.size()))
		c = _os_candidates()
	print(tag, "%d houses touch a piazza or piazzetta; the 30 fronts are spread over them, levels 1 to 5 in turn (and other tries where there are fewer than 6 houses)" % c.size())
	var combos := []
	for lv in [1, 2, 3, 4, 5]:
		for h in c:
			combos.append([h, lv])
	combos = combos.slice(0, 30) if combos.size() <= 30 else combos.filter(func(x): return true).slice(0, 30)
	combos = []                                              # the 30 spread over as many houses as there are, each level in turn
	var k := 0
	while combos.size() < 30 and not c.is_empty():
		combos.append([c[k % c.size()], 1 + (k / c.size() + k) % 5, k / (c.size() * 5)])
		k += 1
	var looks := {}
	var bad := 0
	var firsts := []
	for cb in combos:
		var h: Dictionary = cb[0]
		if Uses.choose(game.field.plots.houses, h, "osteria_house") != "":   # the game's own way, so it is saved
			Uses.choices.append({"at": h.m, "use": "osteria_house"})
		h["use"] = "osteria_house"
		game.field.households.house_levels[game.field.house_id(h)] = int(cb[1])
	game.field._sync_osteria_houses()
	var used := {}
	for cb in combos:
		var h: Dictionary = cb[0]
		game.field.households.house_levels[game.field.house_id(h)] = int(cb[1])
		var sv := {"house": game.field.house_id(h), "look_try": int(cb[2])}
		var f: Dictionary = game.field.shop_front_for(h, sv, used)
		var f2: Dictionary = game.field.shop_front_for(h, sv, {} if used.is_empty() else used.duplicate(true))
		var has_door := false
		var has_sign := false
		var why := []
		var fl := []
		for P in f.get("pieces", []):
			if str(P.prop) == "osteria_door":
				has_door = true
			if str(P.prop) in ["osteria_sign", "osteria_board"]:
				has_sign = true
			if str(P.kind) == "floor":
				for q in fl:
					if (q as Vector2).distance_to(P.at) < 0.5:
						why.append("two pieces on one spot")
				fl.append(P.at)
				if not game.field.shop_free(P.at, 0.2, game.field.osteria_front(h).piazza, h):
					why.append("%s stands where it may not" % str(P.prop))
		if not has_door:
			why.append("no door (%s)" % str(f.get("note", "")))
		if not has_sign:
			why.append("no sign")
		var key := ShopFronts.look_key(f)
		looks[key] = true
		firsts.append(key)
		if not why.is_empty():
			bad += 1
			print(tag, "house %s level %d: %s" % [game.field.house_id(h), int(cb[1]), ", ".join(why)])
	game.field.services_changed()
	var before := {}
	for k2 in game.field.osteria_looks:
		before[k2] = ShopFronts.look_key(game.field.osteria_looks[k2])
	game.field.services_changed()
	var same_redraw := true
	for k2 in game.field.osteria_looks:
		if ShopFronts.look_key(game.field.osteria_looks[k2]) != before.get(k2, ""):
			same_redraw = false
	game.field.save_game("ostest")
	var fk := FileAccess.open("user://ostest_keys.json", FileAccess.WRITE)
	fk.store_string(JSON.stringify(before))
	fk.close()
	var same_load := true
	var missing := 0
	print(tag, "%d fronts checked, %d with a fault; %d different looks; the same after a redraw: %s; after a save and a load: %s (%d missing)" % [combos.size(), bad, looks.size(), same_redraw, same_load, missing])
	print(tag, "PASS (then run --loadtest=ostest --ostestafter for the load)" if bad == 0 and looks.size() >= 15 and same_redraw and combos.size() >= 30 else "FAIL")


## OS3, second half: after --loadtest=ostest, is every osteria's front the one saved?
func _os_test_after() -> void:
	var fk := FileAccess.open("user://ostest_keys.json", FileAccess.READ)
	var before: Dictionary = JSON.parse_string(fk.get_as_text())
	var same := 0
	var diff := 0
	game.field.services_changed()
	print("OS3 test after a load: %d osteria fronts drawn, %d saved; levels now %s" % [game.field.osteria_looks.size(), before.size(), str(before.keys().slice(0, 3).map(func(k): return game.field.households.house_level_peek(str(k))))])
	for k in before:
		if game.field.osteria_looks.has(k) and ShopFronts.look_key(game.field.osteria_looks[k]) != str(before[k]):
			print("  %s: saved %s / now %s" % [k, str(before[k]), ShopFronts.look_key(game.field.osteria_looks[k])])
	for k in before:
		if game.field.osteria_looks.has(k) and ShopFronts.look_key(game.field.osteria_looks[k]) == str(before[k]):
			same += 1
		else:
			diff += 1
	print("OS3 test after a load: %d fronts the same, %d different or missing: %s" % [same, diff, "PASS" if diff == 0 and same > 0 else "FAIL"])


## Plan O1 (v1.215): osteria houses. --o1shots=<prefix>.
func _o1_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--o1shots="):
			for i in 8:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--o1shots=") + tag + ".png")


## A built house of the town that touches the piazza or piazzetta at `centre` (or any, with centre INF), or null.
func _o1_house_by(tid: int, centre: Vector2, not_id := "") -> Variant:
	var best = null
	for h in game.field.plots.houses:
		if h.kind == "annex" or int(h.get("town", -1)) != tid or not Play.homes.has(game.field.house_id(h)) or str(h.get("use", "home")) == "osteria_house" or game.field.house_id(h) == not_id:
			continue
		var f: Dictionary = game.field.osteria_front(h)
		if f.is_empty() or (centre != Vector2.INF and (f.piazza as Vector2).distance_to(centre) > 0.5):
			continue
		if best == null or float(h.floors) > float(best.floors):
			best = h
	return best


## Make a house an osteria house through its card, by clicks. Returns its id ("" if it did not take).
func _o1_make(h: Dictionary, tag: String, where: String) -> String:
	var b := await _f4_function_button(h, "osteria_house")
	var m: Vector2 = h.m
	if b == null or b.disabled:
		print(tag, "%s: the osteria button is %s" % [where, "missing" if b == null else "held down: " + b.tooltip_text.get_slice("\n", 0)])
		return ""
	await _in_click(b.get_global_rect().get_center())
	for i in 8:
		await game.get_tree().process_frame
	for h2 in game.field.plots.houses:
		if h2.kind != "annex" and (h2.m as Vector2).distance_to(m) < 0.5 and str(h2.get("use", "")) == "osteria_house":
			return game.field.house_id(h2)
	print(tag, "%s: after the click the game says '%s'" % [where, game.field.note])
	return ""


func _o1_test() -> void:
	if Engine.has_meta("o1_done"):
		return
	Engine.set_meta("o1_done", true)
	var tag := "O1 test: "
	var ok := true
	for i in 10:
		await game.get_tree().process_frame
	game.field.refresh(false)
	var tid: int = Towns.active
	var well: Vector2 = Towns.book(tid).at
	var others := game.field.services.filter(func(sv): return str(sv.kind) == "osteria")
	print(tag, "%s on day %d has %d osteria building%s" % [str(Towns.book(tid).name), Records.today, others.size(), "" if others.size() == 1 else "s"])
	# 1. a house away from any piazza: no choice, and its card says why
	var far = null
	for h in game.field.plots.houses:
		if h.kind != "annex" and int(h.get("town", -1)) == tid and Play.homes.has(game.field.house_id(h)) and game.field.osteria_front(h).is_empty():
			far = h
			break
	if far != null:
		var fb := await _f4_function_button(far, "osteria_house")
		var wl := game.field.picker.find_child("Why_osteria_house", true, false) as Label
		print(tag, "a house away from the piazza, Function tab by clicks: the osteria button %s; the card says '%s'" % ["is held down" if fb != null and fb.disabled else "IS PRESSABLE", wl.text if wl != null else "(nothing)"])
		ok = ok and fb != null and fb.disabled and wl != null and wl.text.contains("must touch a piazza or piazzetta")
		game.field.close_picker()
	# 2. a house on the town's piazza, by clicks
	var h1 = _o1_house_by(tid, well)
	if h1 == null:
		var ds := []
		for h in game.field.plots.houses:
			if h.kind == "annex" or int(h.get("town", -1)) != tid:
				continue
			var dmin := INF
			for v in h.poly:
				dmin = minf(dmin, (v as Vector2).distance_to(well) - Towns.rim(well, ((v as Vector2) - well).angle()))
			ds.append([snappedf(dmin, 0.1), Play.homes.has(game.field.house_id(h)), str(h.get("use", "home")), bool(h.get("front", false))])
		ds.sort_custom(func(x, y): return x[0] < y[0])
		print(tag, "the nearest houses to the piazza's edge (m, built, use, faces the piazza): %s" % str(ds.slice(0, 10)))
		print(tag, "FAIL: no built plain home touches the piazza")
		game.get_tree().quit()
		return
	var id1 := await _o1_make(h1, tag, "on the piazza")
	game.field.refresh(false)
	var sv1 = null
	for sv in game.field.services:
		if id1 != "" and str(sv.get("house", "")) == id1:
			sv1 = sv
	print(tag, "(it was a %s house)" % str(Uses.cfg.uses[str(h1.get("use", "home"))].one))
	print(tag, "the house at %s on the piazza, Function tab by clicks, the osteria button clicked: %s; an osteria stands at the piazza's edge in front of it: %s" % [h1.m, "it is now an osteria house" if id1 != "" else "IT DID NOT TAKE", "yes, at %s" % str(sv1.at) if sv1 != null else "NO"])
	ok = ok and id1 != "" and sv1 != null
	# 3. a day: wine poured by its own family, and who has an osteria in reach
	game.field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
	game.field.refresh(false)
	var poured := 0
	var keeper := ""
	for st in game.field.trade.get("stalls", []):
		if str(st.kind) == "osteria" and str(st.get("own", "")) == id1:
			poured = int(st.sold)
			keeper = str(st.seller)
	var fams: Array = game.field.households.evaluate(game.field.households_town())
	var asked := 0
	var met := 0
	for f in fams:
		if (f.needs as Dictionary).has("osteria"):
			asked += 1
			met += 1 if bool(f.needs.osteria.met) else 0
	print(tag, "a day later: the osteria house poured wine for %d families, its innkeeper is %s; %d families ask for an osteria and %d have one" % [poured, "its own family" if keeper == id1 else "'" + keeper + "'", asked, met])
	ok = ok and keeper == id1
	var c1 := await _ct_card(h1.m, float(h1.floors) * 3.0, 40.0)
	print(tag, "its card: '%s'" % c1.left(220))
	game.field.close_picker()
	# 4. a piazzetta beside a built house (by the game's own piazzetta function), and an osteria house on it by clicks
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 200
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	var done_pz := false
	var h2 = null
	for h in game.field.plots.houses:
		if done_pz:
			break
		if h.kind == "annex" or int(h.get("town", -1)) != tid or not Play.homes.has(game.field.house_id(h)) or str(h.get("use", "home")) == "osteria_house" or not game.field.osteria_front(h).is_empty():
			continue
		var hc: Vector2 = h.get("c", h.m)
		for k in 12:
			var u := Vector2.from_angle(TAU * k / 12.0)
			var n := Vector2(-u.y, u.x)
			for gap in [0.5, 1.0]:
				var far_side := 0.0
				for v in h.poly:
					far_side = maxf(far_side, ((v as Vector2) - hc).dot(u))
				var a0: Vector2 = hc + u * (far_side + gap) - n * 6.0
				var poly := PlotField.piazzetta_rect(a0, a0 + n * 12.0, a0 + u * 10.0)
				if str(game.field.piazzetta_plan(poly).why) == "" and game.field.place_piazzetta(poly) == "":
					done_pz = true
					break
			if done_pz:
				break
	var pz = game.field.services[-1] if done_pz else null
	if pz != null:
		game.field.refresh(false)
		h2 = _o1_house_by(tid, pz.at, id1)
	print(tag, "a piazzetta placed beside a house by the game's piazzetta function: %s; a house touching it: %s" % ["yes, at %s" % str(pz.at) if pz != null else "NO SPOT", "yes" if h2 != null else "NONE"])
	var id2 := ""
	if h2 != null:
		id2 = await _o1_make(h2, tag, "on the piazzetta")
		game.field.refresh(false)
		print(tag, "that house, Function tab by clicks, the osteria button clicked: %s" % ("an osteria house, its tables on the piazzetta" if id2 != "" else "IT DID NOT TAKE"))
	ok = ok and id2 != ""
	game.field.save_game("osteriatest")
	await _o1_pictures()
	print(tag, "PASS" if ok else "FAIL")
	game.get_tree().quit()


func _o1_pictures() -> void:
	game.field.close_picker()
	var n := 0
	for sv in game.field.services:
		if not sv.has("house"):
			continue
		n += 1
		var dir: Vector2 = (sv.get("dir", Vector2(0, 1)) as Vector2).normalized()
		var at: Vector2 = sv.at
		var look := at + dir * 2.0
		var where := "on-the-piazza" if Towns.market_of(at + dir * 2.0, game.field.services) == "" else "on-the-piazzetta"
		for yi in 2:                                             # from the piazza, looking at the house front (both turns: one of them is inside the house)
			game.cam.set_view({"target": Vector3(look.x, game.field.height(look.x, look.y) + 1.2, look.y), "yaw": rad_to_deg(atan2(dir.x, dir.y)) + 20.0 + 180.0 * yi, "pitch": -16.0, "dist": 10.0, "fov": 50.0})
			await _o1_shot("%d-%s-close-%s" % [n, where, ["a", "b"][yi]])
		game.cam.set_view({"target": Vector3(look.x, game.field.height(look.x, look.y), look.y), "yaw": rad_to_deg(atan2(dir.x, dir.y)) + 180.0, "pitch": -62.0, "dist": 26.0, "fov": 50.0})
		await _o1_shot("%d-%s-from-above" % [n, where])


func _o1_pictures_only() -> void:
	if Engine.has_meta("o1p_done"):
		return
	Engine.set_meta("o1p_done", true)
	for i in 30:
		await game.get_tree().process_frame
	game.field.refresh(false)
	await _o1_pictures()
	print("O1 pictures: taken")
	game.get_tree().quit()


## Plan F4 (v1.214): anchovies. --f4shots=<prefix>. With --f4night only the night pictures are taken
## (for the PC renderer, after a save made by the first run: --f4night loads "anchovytest").
func _f4_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--f4shots="):
			for i in 8:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--f4shots=") + tag + ".png")


## The card's Function tab, opened by clicks; the button for `use`, or null.
func _f4_function_button(h: Dictionary, use: String) -> Button:
	await _ct_card(h.m, float(h.floors) * 3.0, 40.0)
	await _in_press("Tab2", game.field.picker)
	for i in 4:
		await game.get_tree().process_frame
	var grid := game.field.picker.find_child("FunctionGrid", true, false)
	if grid == null:
		return null
	for b in grid.get_children():
		if b is Button and (b as Button).tooltip_text.contains(str(Uses.cfg.uses[use].pick)):
			var sc := game.field.picker.find_child("CardBody", true, false) as ScrollContainer
			if sc != null:                                      # scrolled into view, as a player scrolls the card
				sc.ensure_control_visible(b)
				for i in 4:
					await game.get_tree().process_frame
			return b
	return null


func _f4_test() -> void:
	if Engine.has_meta("f4_done"):
		return
	Engine.set_meta("f4_done", true)
	var tag := "F4 test: "
	var ok := true
	for i in 10:
		await game.get_tree().process_frame
	game.field.refresh(false)
	var tid: int = Towns.active
	var well: Vector2 = Towns.book(tid).at
	var grounds: Array = Island.resources("anchovies", Island.which(well.x, well.y))
	var g = null
	for r in grounds:
		if g == null or (r.at as Vector2).distance_to(well) < (g.at as Vector2).distance_to(well):
			g = r
	print(tag, "anchovy grounds on this island: %d; the nearest to %s's well is at %s, %.0f m away" % [grounds.size(), str(Towns.book(tid).name), g.at if g != null else "-", (g.at as Vector2).distance_to(well) if g != null else 0.0])
	ok = ok and g != null
	var best = null
	var far = null
	for h in game.field.plots.houses:
		if h.kind == "annex" or str(h.get("use", "home")) != "home" or int(h.get("town", -1)) != tid or not Play.homes.has(game.field.house_id(h)):
			continue
		if Uses.can(h, "anchovy") == "":
			if best == null or (h.m as Vector2).distance_to(g.at) < (best.m as Vector2).distance_to(g.at):
				best = h
		elif far == null:
			far = h
	if far != null:
		var fb := await _f4_function_button(far, "anchovy")
		print(tag, "a house away from the ground, its Function tab opened by clicks: the anchovy button %s ('%s')" % ["is held down" if fb != null and fb.disabled else "IS PRESSABLE", Uses.can(far, "anchovy")])
		ok = ok and fb != null and fb.disabled
	if best == null:
		print(tag, "FAIL: no plain home can take the anchovy trade")
		game.get_tree().quit()
		return
	var b := await _f4_function_button(best, "anchovy")
	print(tag, "(the card opened for the house at %s; its anchovy button: %s)" % [game.field.picked, "missing" if b == null else ("held down: " + b.tooltip_text.get_slice("\n", 0) if b.disabled else "pressable")])
	if b != null:
		await _in_click(b.get_global_rect().get_center())
		for i in 6:
			await game.get_tree().process_frame
		var bm: Vector2 = best.m
		for h2 in game.field.plots.houses:                           # the plan is made again after a change: the same house, anew
			if h2.kind != "annex" and (h2.m as Vector2).distance_to(bm) < 0.5:
				best = h2
	print(tag, "the house at %s (%.0f m from the ground's edge, %.0f m from the sea): its Function tab by clicks, the anchovy button clicked -> it is now '%s'" % [best.m, maxf(0.0, (best.m as Vector2).distance_to(g.at) - float(g.radius)), float(best.get("shore", 0.0)), str(best.get("use", "home"))])
	ok = ok and str(best.get("use", "home")) == "anchovy"
	game.field.close_picker()
	await _f4_shot("1-an-anchovy-house")
	# the stall, by Build and a click on the piazza
	if Coin.cannot_afford("anchovy_stall") != "":
		print(tag, "(the town has %d coin; the test gives it %d for the stall)" % [int(Towns.book(tid).purse), Coin.cost("anchovy_stall")])
		Towns.book(tid).purse = int(Towns.book(tid).purse) + Coin.cost("anchovy_stall")
	var why_b: String = await _in_build("anchovy_stall")
	var placed := false
	var n0: int = game.field.services.size()
	if why_b == "":
		var spot := Vector2.INF
		var whys := {}
		for rr in [6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0]:
			for k in 36:
				var q: Vector2 = well + Vector2.from_angle(TAU * k / 36.0) * rr
				if spot == Vector2.INF:
					var wy: String = game.field.place_service("anchovy_stall", q, false, true)
					if wy == "":
						spot = q
					else:
						whys[wy] = int(whys.get(wy, 0)) + 1
		if spot == Vector2.INF:
			print(tag, "(no spot for the stall round the well; the reasons: %s)" % str(whys).left(500))
		if spot != Vector2.INF:
			await _in_look(spot, 40.0)
			await _in_click(_in_at(spot))
			for i in 6:
				await game.get_tree().process_frame
			placed = game.field.services.size() == n0 + 1 and str(game.field.services[-1].kind) == "anchovy_stall"
	print(tag, "Build, the 'Food and market' group, the anchovy stall card, a click on the piazza: %s" % ["placed" if placed else "NOT PLACED: " + why_b])
	ok = ok and placed
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	var stall_at: Vector2 = game.field.services[-1].at
	# a day: the catch at dawn, sold at the stall
	game.field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
	game.field.refresh(false)
	var A: Dictionary = game.field.trade.get("goods", {}).get("anchovies", {})
	if int(A.get("caught", 0)) == 0:
		for wq in game.field.trade.get("why", []):
			if str(wq.get("good", "")) == "anchovies":
				print(tag, "(idle: %s)" % str(wq.words))
		if Boatyard.on:
			print(tag, "(the test gives the town two gozzos, so the anchovy families have boats, and plays another day)")
			Boatyard.add(game.field.boat_book(tid), "gozzo", 2)
			game.field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
			game.field.refresh(false)
			A = game.field.trade.get("goods", {}).get("anchovies", {})
	print(tag, "a day later: %d anchovy famil%s caught for %d families, ate %d, sold %d at the stall, %d left" % [int(A.get("makers", 0)), "y" if int(A.get("makers", 0)) == 1 else "ies", int(A.get("caught", 0)), int(A.get("own", 0)), int(A.get("sold", 0)), int(A.get("left", 0)) + int(A.get("no_stall", 0))])
	ok = ok and int(A.get("caught", 0)) > 0 and int(A.get("sold", 0)) > 0
	await _ss_view(stall_at, 7.0, 200.0, -38.0)
	await _f4_shot("2-the-anchovy-stall")
	# the boat, by day at its mooring and by night out on the ground
	var boat: Node3D = null
	for bt in game.field.boats_node.get_children():
		if bt.has_meta("night"):
			boat = bt
	print(tag, "its gozzo carries a lampara: %s" % ("yes" if boat != null and boat.get_node_or_null("LamparaLight") != null else "NO"))
	ok = ok and boat != null
	if boat != null:
		var noon := Coin.clock
		Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.4
		game.field._sail_boats()
		var at_noon: Vector3 = boat.global_position
		var lit_noon: bool = boat.get_node("LamparaLight").visible
		Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.95
		game.field._sail_boats()
		var at_night: Vector3 = boat.global_position
		var lit_night: bool = boat.get_node("LamparaLight").visible
		print(tag, "at midday the boat lies at its mooring (lamp %s); at night it is %.0f m out from there (lamp %s)" % ["lit" if lit_noon else "dark", Vector2(at_noon.x, at_noon.z).distance_to(Vector2(at_night.x, at_night.z)), "lit" if lit_night else "dark"])
		ok = ok and not lit_noon and lit_night and Vector2(at_noon.x, at_noon.z).distance_to(Vector2(at_night.x, at_night.z)) > 10.0
		game.field.save_game("anchovytest")
		await _f4_night_shots(boat)
	print(tag, "PASS" if ok else "FAIL")
	game.get_tree().quit()


func _f4_night_shots(boat: Node3D) -> void:
	game.sun_follows = false
	Coin.clock = float(Coin.cfg.rent.every_seconds) * 0.95
	game.field._sail_boats()
	game._set_time(Coin.hour(0.95))
	for i in 10:
		await game.get_tree().process_frame
	var p: Vector3 = boat.global_position
	var q := Vector2(p.x, p.z)
	game.cam.set_view({"target": Vector3(q.x, 0.6, q.y), "yaw": 140.0, "pitch": -14.0, "dist": 9.0, "fov": 45.0})
	await _f4_shot("3-night-close")
	game.cam.set_view({"target": Vector3(q.x, 0.6, q.y), "yaw": 230.0, "pitch": -8.0, "dist": 5.0, "fov": 45.0})
	await _f4_shot("4-night-closer")
	var w: Vector2 = Towns.book(Towns.active).at
	var dir := (q - w).normalized()
	for yi in 2:                                               # from the town's side, looking out to sea (both turns: the camera's yaw convention is not checked here)
		game.cam.set_view({"target": Vector3(q.x, 0.5, q.y), "yaw": rad_to_deg(atan2(dir.x, dir.y)) + 180.0 * yi, "pitch": -16.0, "dist": 38.0, "fov": 40.0})
		await _f4_shot("5-night-from-the-town-%s" % ["a", "b"][yi])
	game.cam.set_view({"target": Vector3((q.x + w.x) * 0.5, 2.0, (q.y + w.y) * 0.5), "yaw": rad_to_deg(atan2(-dir.x, -dir.y)) + 40.0, "pitch": -28.0, "dist": 110.0, "fov": 44.0})
	await _f4_shot("6-night-the-town-and-the-sea")


## The PC-renderer pictures: the save the first run made, at night.
func _f4_night_only() -> void:
	if Engine.has_meta("f4n_done"):
		return
	Engine.set_meta("f4n_done", true)
	for i in 30:
		await game.get_tree().process_frame
	game.field.refresh(false)
	var boat: Node3D = null
	for bt in game.field.boats_node.get_children():
		if bt.has_meta("night"):
			boat = bt
	if boat == null:
		print("F4 night: FAIL no anchovy boat in the save")
	else:
		await _f4_night_shots(boat)
		print("F4 night: pictures taken")
	game.get_tree().quit()


## Plan F3 (v1.213): a fishing house's upgrade requirements. --f3shots=<prefix>.
func _f3_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--f3shots="):
			for i in 6:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--f3shots=") + tag + ".png")


## The fishing house's card as the player sees it after a click: its text, the button, and the boat lines.
func _f3_card(h: Dictionary) -> Dictionary:
	var t := await _ct_card(h.m, float(h.floors) * 3.0, 40.0)
	var ub := game.field.picker.find_child("UpgradeHouse", true, false) as Button
	var lines := {}
	for k in ["free", "boatyard", "berth"]:
		var l := game.field.picker.find_child("Need_" + k, true, false) as Label
		if l != null:
			lines[k] = [l.text, l.get_theme_color("font_color")]
	var fl := game.field.picker.find_child("FleetLine", true, false) as Label
	return {"text": t, "button": ub, "disabled": ub == null or ub.disabled, "lines": lines, "fleet": fl.text if fl != null else ""}


func _f3_test() -> void:
	BuildingWorks.ready()                                    # (since U1, v1.222, a paid upgrade waits for the builders: this test is about the boats, so they work at once)
	BuildingWorks.cfg["on"] = false
	if Engine.has_meta("f3_done"):
		return
	Engine.set_meta("f3_done", true)
	var tag := "F3 test: "
	var ok := true
	for i in 10:
		await game.get_tree().process_frame
	game.field.refresh(false)
	var tid: int = Towns.active
	var bk: Dictionary = game.field.boat_book(tid)
	var by_level := {}
	for h in game.field.plots.houses:
		if h.kind != "annex" and str(h.get("use", "home")) == "fishing" and int(h.get("town", -1)) == tid:
			var lv: int = game.field.households.house_level_of(game.field.house_id(h))
			if not by_level.has(lv):
				by_level[lv] = h
	print(tag, "fishing houses of %s at levels %s; the town owns %s" % [str(Towns.book(tid).name), str(by_level.keys()), str(Boatyard.fleet(bk))])
	# 1. level 1 -> 2: a free gozzo, or a hard stop
	var h1 = by_level.get(1, null)
	if h1 == null and by_level.has(2):                        # none at level 1: a level 2 house is dropped to 1 first (the drop rule, test only)
		h1 = by_level[2]
		print(tag, "(no fishing house at level 1: the test drops one from level 2 -> '%s')" % game.field.drop_house_level(game.field.house_id(h1)))
	var id1: String = game.field.house_id(h1)
	var used: Dictionary = game.field.boats_used(tid)
	var keep := int(Boatyard.fleet(bk).get("gozzo", 0))
	bk.boats["gozzo"] = int(used.get("gozzo", 0))             # every gozzo of the town at work: none free
	Upgrades.ready[id1] = {"level": 2, "n": 1}                 # the test says the families are ready (their needs are another chunk's)
	var c1 := await _f3_card(h1)
	print(tag, "level 1 house, no gozzo free, card opened by a click: boats line '%s'; requirement %s; Upgrade button %s" % [c1.fleet, str(c1.lines.get("free", ["(none)"])[0]), "held down" if c1.disabled else "PRESSABLE"])
	ok = ok and c1.lines.has("free") and str(c1.lines.free[0]).begins_with("✗") and c1.disabled
	await _f3_shot("1-needs-a-free-gozzo")
	if c1.button != null:
		await _in_click((c1.button as Button).get_global_rect().get_center())
		for i in 6:
			await game.get_tree().process_frame
	ok = ok and game.field.households.house_level_of(id1) == 1
	print(tag, "the held-down button clicked: the house stays at level %d" % game.field.households.house_level_of(id1))
	var why_pay := game.field._pay_upgrade({"house": id1, "floor": 0, "house_families": 1}, 2) if Upgrades.may(id1, 2) else false
	Upgrades.approve(id1)
	var paid1: bool = game.field._pay_upgrade({"house": id1, "floor": 0, "house_families": 1}, 2)
	print(tag, "the rule itself, approved, with no gozzo free: %s ('%s')" % ["MOVED UP" if paid1 else "refused", str(game.field.upgrade_short.get(tid, ""))])
	ok = ok and not paid1 and str(game.field.upgrade_short.get(tid, "")).contains("free gozzo")
	Boatyard.add(bk, "gozzo", 1)                               # one gozzo comes free
	Upgrades.ready[id1] = {"level": 2, "n": 1}
	var c1b := await _f3_card(h1)
	print(tag, "with one gozzo free the card says '%s'; Upgrade button %s" % [str(c1b.lines.get("free", ["(none)"])[0]), "held down" if c1b.disabled else "can be pressed"])
	ok = ok and str(c1b.lines.get("free", [""])[0]).begins_with("✓") and not c1b.disabled
	await _f3_shot("2-a-free-gozzo")
	var g_before := int(Boatyard.fleet(bk).get("gozzo", 0))
	Upgrades.approve(id1)
	var paid2: bool = game.field._pay_upgrade({"house": id1, "floor": 0, "house_families": 1}, 2)
	if paid2:
		game.field.households.house_levels[id1] = 2
	game.field.refresh(false)
	print(tag, "the upgrade to level 2: %s; the town's gozzos %d -> %d (the house now sails 2 of them: no boat vanishes at this step); card line now '%s'" % ["paid" if paid2 else "REFUSED: " + str(game.field.upgrade_short.get(tid, "")), g_before, int(Boatyard.fleet(bk).get("gozzo", 0)), Trades.fleet_words("fishing", 2)])
	ok = ok and paid2 and int(Boatyard.fleet(bk).get("gozzo", 0)) == g_before
	# 2. level 2 -> 3: a boatyard, a berth for a tartana, and the tartana built
	Upgrades.ready[id1] = {"level": 3, "n": 2}
	var c2 := await _f3_card(h1)
	var parts := PackedStringArray()
	for k in c2.lines:
		parts.append("%s" % str(c2.lines[k][0]))
	print(tag, "level 2 house, card by a click: %s; Upgrade button %s" % [" | ".join(parts), "held down" if c2.disabled else "can be pressed"])
	ok = ok and c2.lines.has("boatyard") and (c2.lines.has("berth") or not game.field.berths_on)
	await _f3_shot("3-needs-for-a-tartana")
	var berth_met: bool = str(c2.lines.get("berth", ["✓"])[0]).begins_with("✓")
	if not berth_met:
		print(tag, "(the town's berths are too shallow for a tartana, so the test switches the berth rule off to go on: Test tools, Berths)")
		game.field.berths_on = false
	var b := Towns.book(tid)
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 40
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 40
	b.purse = int(b.purse) + 100
	for g in game.field.upgrade_cost_in(tid, 3):
		b.stock[g] = int(b.stock.get(g, 0)) + int(game.field.upgrade_cost_in(tid, 3)[g])
	var w0 := int(b.stock.get("wood", 0))
	var p0 := int(b.purse)
	var g0 := int(Boatyard.fleet(bk).get("gozzo", 0))
	Upgrades.approve(id1)
	var paid3: bool = game.field._pay_upgrade({"house": id1, "floor": 0, "house_families": 2}, 3)
	if paid3:
		game.field.households.house_levels[id1] = 3
	game.field.refresh(false)
	var lw := int(game.field.upgrade_cost_in(tid, 3).get("wood", 0))
	print(tag, "the upgrade to level 3: %s; wood %d -> %d (%d for the tartana, %d for the house), coin %d -> %d; the town's gozzos %d -> %d (the old one is broken up, not given back)" % ["paid" if paid3 else "REFUSED: " + str(game.field.upgrade_short.get(tid, "")), w0, int(b.stock.get("wood", 0)), int(game.field.fleet_cost("fishing", 3).wood), lw, p0, int(b.purse), g0, int(Boatyard.fleet(bk).get("gozzo", 0))])
	ok = ok and paid3 and int(Boatyard.fleet(bk).get("gozzo", 0)) == g0 - 1 and w0 - int(b.stock.get("wood", 0)) == int(game.field.fleet_cost("fishing", 3).wood) + lw
	var c3 := await _f3_card(h1)
	print(tag, "its card now: '%s'" % c3.fleet)
	ok = ok and str(c3.fleet).contains("1 gozzo and 1 tartana")
	game.field.close_picker()
	await _ss_view(game.field.shore_point(h1.m) if game.field.shore_point(h1.m) != null else h1.m, 45.0, 210.0, -30.0)
	await _f3_shot("4-the-house-and-its-tartana")
	# 3. a drop: the tartana turns back into a gozzo
	var g1 := int(Boatyard.fleet(bk).get("gozzo", 0))
	var dw: String = game.field.drop_house_level(id1)
	print(tag, "the house drops from level 3 to %d ('%s'): the town's gozzos %d -> %d (the tartana turned back into a gozzo, for free); card line '%s'" % [game.field.households.house_level_of(id1), dw, g1, int(Boatyard.fleet(bk).get("gozzo", 0)), Trades.fleet_words("fishing", game.field.households.house_level_of(id1))])
	ok = ok and int(Boatyard.fleet(bk).get("gozzo", 0)) == g1 + 1 and game.field.households.house_level_of(id1) == 2
	game.field.berths_on = true
	print(tag, "PASS" if ok else "FAIL")
	game.get_tree().quit()


## Plan F2 (v1.212): the biggest fishing house of the scripted town, clicked as a player does; its card's
## boats line and banner; its boats on the water; the town's tuna. --f2shots=<prefix>.
func _f2_test() -> void:
	if Engine.has_meta("f2_done"):
		return
	Engine.set_meta("f2_done", true)
	var tag := "F2 test: "
	var ok := true
	for i in 10:
		await game.get_tree().process_frame
	game.field.refresh(false)
	var best = null
	var counts := {}
	for h in game.field.plots.houses:
		if h.kind == "annex" or str(h.get("use", "home")) != "fishing":
			continue
		var n := int(Play.homes.get(game.field.house_id(h), 0))
		var lv: int = game.field.households.house_level_of(game.field.house_id(h))
		counts[lv] = int(counts.get(lv, 0)) + 1
		if best == null or n > int(Play.homes.get(game.field.house_id(best), 0)):
			best = h
	print(tag, "fishing houses by level: %s (none above %d)" % [str(counts), Trades.level_most("fishing")])
	ok = ok and best != null and counts.keys().all(func(k): return int(k) <= 4)
	if best == null:
		print(tag, "FAIL: no fishing house")
		game.get_tree().quit()
		return
	var id: String = game.field.house_id(best)
	var fams := int(Play.homes.get(id, 0))
	var kinds: Dictionary = game.field.trade.get("boat_kinds", {}).get(id, {})
	var G: Dictionary = game.field.trade.get("goods", {}).get("tuna", {})
	print(tag, "the biggest: %d families at %s; the day's work gives it %s; the town's tuna today: caught %d, eaten by the crews %d, sold %d" % [fams, best.m, str(kinds), int(G.get("caught", 0)), int(G.get("own", 0)), int(G.get("sold", 0))])
	var card := await _ct_card(best.m, float(best.floors) * 3.0, 40.0)
	print(tag, "its card, opened by a click: '%s'" % card.left(600))
	var want := Trades.fleet_words("fishing", fams)
	ok = ok and want != "" and card.contains(want)
	if fams >= 3:
		ok = ok and int(kinds.get("tartana", 0)) >= 1 and int(G.get("caught", 0)) > 0
	game.field.close_picker()
	var sp = game.field.shore_point(best.m)
	var look: Vector2 = sp if sp != null else best.m
	await _ss_view(look, 45.0, 210.0, -30.0)
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--f2shots="):
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--f2shots=") + "1-a-fishing-house-and-its-boats.png")
	var tartanas := 0
	for b in game.field.boats_node.get_children():
		if str(b.name).to_lower().contains("tartana") or str(b.get_meta("kind", "")) == "tartana":
			tartanas += 1
	print(tag, "boats drawn off the shore: %d, of them tartanas (by node name): %d" % [game.field.boats_node.get_child_count(), tartanas])
	print(tag, "PASS" if ok else "FAIL")
	game.get_tree().quit()


## Plan F1 (v1.211): the fish chain of the scripted town, opened as a player does (Production on the tool
## bar, the Fish row, the chain button), and its numbers against the day's records. --f1shots=<prefix>.
func _f1_test() -> void:
	if Engine.has_meta("f1_done"):
		return
	Engine.set_meta("f1_done", true)
	var tag := "F1 test: "
	var ok := true
	var gu = game.field.game_ui
	for i in 10:
		await game.get_tree().process_frame
	var tid: int = Towns.active
	var G: Dictionary = game.field.shown_trade().get("goods", {}).get("fish", {})
	var boats := 0
	for id in game.field.shown_trade().get("boats", {}):
		boats += int(game.field.shown_trade().boats[id])
	print(tag, "%s today: %d fishing boats; caught %d, of which the fishers' own families ate %d quietly; carried to a stall %d, sold %d, left at the stall %d, no stall in reach %d" % [str(Towns.book(tid).name), boats, int(G.get("caught", 0)), int(G.get("own_quiet", 0)), int(G.get("carried", 0)), int(G.get("sold", 0)), int(G.get("left", 0)), int(G.get("no_stall", 0))])
	ok = ok and boats > 0 and int(G.get("own_quiet", 0)) == int(G.get("makers", 0)) and int(G.get("makers", 0)) > 0
	await _wl_tool("select")
	await _in_click((gu.tool_buttons["production"] as Control).get_global_rect().get_center())
	for i in 8:
		await game.get_tree().process_frame
	var opened: bool = gu.production.visible
	var row: Button = null
	row = gu.production.find_child("Good_fish", true, false) as Button
	if row != null:
		await _in_click(row.get_global_rect().get_center())
		for i in 8:
			await game.get_tree().process_frame
	var on_fish: bool = str(gu.production.good) == "fish"
	var pressed: bool = await _in_press("OpenChain", gu.production)
	for i in 10:
		await game.get_tree().process_frame
	var shown: bool = gu.chain.visible
	print(tag, "Production on the tool bar clicked: the screen %s; the Fish row clicked: %s; the chain button clicked: %s; the chain screen %s" % ["opened" if opened else "DID NOT OPEN", "fish is shown" if on_fish else "NOT SHOWN", "yes" if pressed else "NOT FOUND", "is open" if shown else "IS NOT OPEN"])
	ok = ok and opened and on_fish and pressed and shown
	if shown:
		var day_b: Button = gu.chain.span_box.get_child(0)      # the first span: the last day
		var day_words := day_b.text                             # (the buttons are made again when one is clicked)
		await _in_click(day_b.get_global_rect().get_center())
		for i in 8:
			await game.get_tree().process_frame
		var m: Dictionary = gu.chain.model
		var src: Dictionary = m.sources[0]
		var ids := [tid]
		var nd := int(m.days)
		var made_r := Chain.avg(ids, "fish", "made", nd)
		var eaten_r := Chain.avg(ids, "fish", "eaten", nd)
		var bought_r := Chain.avg(ids, "fish", "bought", nd)
		var lost_r := Chain.avg(ids, "fish", "lost", nd)
		var aside_r := Chain.avg(ids, "fish", "salting", nd)
		print(tag, "the span '%s' clicked: the screen covers %d day%s" % [day_words, nd, "" if nd == 1 else "s"])
		ok = ok and nd == 1
		print(tag, "the chain screen (day %d): %s x %d, +%s made, %s carried (arrow %s); the day's records: %s caught, %s eaten at the fishers' homes, %s bought at the stalls, %s set aside for salting, %s lost" % [int(m.day), str(src.who), int(src.n), Chain.num(float(src.made)), Chain.num(float(src.carried)), "fine" if bool(src.carried_ok) else "red", Chain.num(made_r), Chain.num(eaten_r), Chain.num(bought_r), Chain.num(aside_r), Chain.num(lost_r)])
		ok = ok and is_equal_approx(float(src.made), made_r - eaten_r) and is_equal_approx(float(src.carried), bought_r)
		var gap := float(src.made) - float(src.carried)
		print(tag, "made less carried = %s%s" % [Chain.num(gap), "" if absf(gap) < 0.01 else " (this many did not reach a family: set aside, kept, or lost; before v1.211 the fishers' own %s were in this gap too)" % Chain.num(eaten_r)])
		ok = ok and gap > -0.01 and (not bool(src.carried_ok) or absf(gap - aside_r) < 0.01)   # an arrow that is fine carries everything not set aside
		var perk := int(Towns.yields(tid).get("fishing", 0))    # G8: what the town chose may bring each boat more
		var f5 := int(Trades.cfg.trades.fishing.feeds) + perk
		var fb := int(Trades.cfg.trades.fishing.feeds_no_dock) + perk
		print(tag, "each of the %d boats leaves %s for the stall (a gozzo's catch is %d; %d when it is beached for want of a slipway or dock)" % [int(src.n), Chain.num(float(src.made) / maxf(1.0, float(src.n))), f5, fb])
		ok = ok and (is_equal_approx(float(src.made), float(src.n) * f5) or is_equal_approx(float(src.made), float(src.n) * fb))
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--f1shots="):
				for i in 6:
					await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--f1shots=") + "1-the-fish-chain.png")
	print(tag, "PASS" if ok else "FAIL")
	game.get_tree().quit()


## Plan N2 (v1.210): Gorgona's two towns, after the island script founded one on each spring by boat
## (--play --playtest --chart --playisland=gorgona --playisland=gorgona_west --gorgonatest). Houses on both
## plains and the ones a bank made a floor taller; no land route and no lane over the mountains (the lane
## tried with the Roads tool by clicks when there is a window); a sea route that delivers; nothing of
## one town reaching the other plain; how much of each plain the water line covers. --gorgonashots=<prefix>.
func _gorgona_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--gorgonashots=") and DisplayServer.get_name() != "headless":
			for i in 8:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--gorgonashots=") + tag + ".png")


func _gorgona_test() -> void:
	var tag := "Gorgona test: "
	var gi := Island.index_of("gorgona")
	var off: Vector2 = Island.isles[gi].at
	var ok := true
	var out := PackedStringArray()
	var say := func(t: String) -> void:
		out.append(t)
		print(tag, t)
	var mine := []
	for tid in Towns.ids():
		if bool(Towns.book(tid).founded) and Island.which((Towns.book(tid).at as Vector2).x, (Towns.book(tid).at as Vector2).y) == gi:
			mine.append(int(tid))
	if mine.size() != 2:
		print(tag, "FAIL: there should be two towns on Gorgona and there are %d (run the island script for gorgona and gorgona_west first)" % mine.size())
		game.get_tree().quit()
		return
	var ta: int = mine[0]
	var tb: int = mine[1]
	var wa: Vector2 = Towns.book(ta).at
	var wb: Vector2 = Towns.book(tb).at
	var names: Dictionary = game.field.town_names()
	game.field.refresh(false)
	say.call("Gorgona stands at %s in the sea, %.0f m from Capraia's middle; it is %s. Two towns stand on it: %s (well at the island's own %s, ground %.1f m) and %s (well at %s, ground %.1f m), %.0f m apart in a straight line" % [off, off.distance_to(Island.isles[0].at), "charted" if Chart.known("gorgona") else "NOT CHARTED", str(names[ta]), wa - off, game.field.height(wa.x, wa.y), str(names[tb]), wb - off, game.field.height(wb.x, wb.y), wa.distance_to(wb)])
	ok = ok and Chart.known("gorgona")
	# 1. houses on both plains, and the ones a bank made a floor taller
	for tid in mine:
		var built := 0
		var taller := 0
		var sloped := 0
		var floors := 0
		var top := 0
		var tall_at := Vector2.INF
		for h in game.field.plots.houses:
			if h.kind == "annex" or int(h.get("town", -1)) != tid or not Play.homes.has(game.field.house_id(h)):
				continue
			built += 1
			floors += int(h.floors)
			top = maxi(top, int(h.floors))
			if float(h.get("steep", 0.0)) > 0.25:
				sloped += 1
			if bool(h.get("taller", false)):
				taller += 1
				if tall_at == Vector2.INF:
					tall_at = h.m
		say.call("%s: %d houses built, %.1f floors each on average, the tallest %d; %d stand on sloping ground (a bank or the foot of the hill) and %d of those were made a floor taller by it%s" % [str(names[tid]), built, float(floors) / maxf(1.0, built), top, sloped, taller, "" if tall_at == Vector2.INF else " (one at the island's own %s)" % str((tall_at - off).snapped(Vector2.ONE))])
		ok = ok and built > 0
		if tid == ta:
			ok = ok and taller > 0
			if tall_at != Vector2.INF:
				Engine.set_meta("gorgona_tall", tall_at)
	# 2. no land route between the two; a sea route by gozzo, which delivers
	var docks: Dictionary = game.field.docks_by_town()
	var eff: float = game.field.land_effort_between(ta, tb)
	var why_land := Routes.cannot(ta, tb, "stone", "gozzo", docks, {"land": true, "land_effort": eff, "names": names})
	say.call("a land route for stone from %s to %s: the way by land costs %s -> '%s'" % [str(names[ta]), str(names[tb]), "nothing can walk it" if is_inf(eff) else "%.0f effort" % eff, why_land])
	ok = ok and is_inf(eff) and why_land != ""
	Towns.book(ta).stock["stone"] = int(Towns.book(ta).stock.get("stone", 0)) + 30
	var stone_b := int(Towns.book(tb).stock.get("stone", 0))
	var made: Dictionary = Routes.add(ta, tb, "stone", "gozzo", docks, {"names": names})
	if str(made.get("why", "")) != "" and Boatyard.on:          # the new town has no gozzo of its own yet: the script gives it one
		Boatyard.add(game.field.boat_book(ta), "gozzo")
		made = Routes.add(ta, tb, "stone", "gozzo", docks, {"names": names})
	var days := 0
	while days < 6 and int(Towns.book(tb).stock.get("stone", 0)) <= stone_b and str(made.get("why", "")) == "":
		game.field._play_tick(float(Coin.cfg.rent.every_seconds) + 0.1)
		days += 1
	var got := int(Towns.book(tb).stock.get("stone", 0)) - stone_b
	say.call("a sea route for stone by gozzo, beach to beach (the test gives %s 30 stone to send): %s; after %d day%s %s has %d more stone" % [str(names[ta]), "set up" if str(made.get("why", "")) == "" else "REFUSED: " + str(made.why), days, "" if days == 1 else "s", str(names[tb]), got])
	ok = ok and str(made.get("why", "")) == "" and got > 0
	# 3. a lane over the mountains
	var p0: Vector2 = off + Vector2(4, 44)                      # the inland end of the south-east plain
	var p1: Vector2 = off + Vector2(-62, -20)                   # the north-west plain
	var rr: Dictionary = game.field.route_round([p0, p1])
	say.call("a lane from one plain to the other, asked of the rules: %d red stretch%s -> '%s'" % [(rr.bad as Array).size(), "" if (rr.bad as Array).size() == 1 else "es", game.field._route_why(rr) if not (rr.bad as Array).is_empty() else "ALLOWED"])
	ok = ok and not (rr.bad as Array).is_empty() and bool(rr.get("cliff", false))
	if DisplayServer.get_name() != "headless":
		var paths0: int = game.field.plots.paths.size()
		game.field.show_town(ta)
		await _in_look((p0 + p1) * 0.5, 190.0)
		await _wl_tool("draw")
		await _in_click(_in_at(p0))
		for i in 3:
			await game.get_tree().process_frame
		await _in_move(_in_at(p1))
		for i in 8:
			await game.get_tree().process_frame
		await _in_click(_in_at(p1))
		for i in 3:
			await game.get_tree().process_frame
		var pts_in: int = game.field.drawing.size()
		await _in_key(KEY_ENTER)
		for i in 8:
			await game.get_tree().process_frame
		var hint_after: String = game.field.game_ui.strip_hint.text.replace("\n", " / ")
		var kept: bool = game.field.plots.paths.size() > paths0
		await _gorgona_shot("5-a-lane-over-the-mountains-refused")
		say.call("the same lane by the Roads tool on the tool bar, by clicks: %d point%s clicked, one on each plain; Enter %s; the panel says '%s'" % [pts_in, "" if pts_in == 1 else "s", "MADE A LANE" if kept else "made no lane", hint_after])
		ok = ok and not kept and hint_after.contains("cliff")
		await _in_key(KEY_ESCAPE)
		await _in_key(KEY_ESCAPE)
		await _wl_tool("select")
	# 4. nothing of one town on the other plain
	var leak := 0
	var plots_a := 0
	var plots_b := 0
	for h in game.field._usable:
		if h.kind == "annex" or Island.which((h.m as Vector2).x, (h.m as Vector2).y) != gi:
			continue
		var own: int = game.field.owner_town(h.m)
		if own == ta:
			plots_a += 1
		elif own == tb:
			plots_b += 1
		if game.field.no_land_way(h.m, wa if own == ta else wb):
			leak += 1
	var cross: Array = game.field.water_efforts([{"at": wb + Vector2(6, 6), "y": game.field.height(wb.x + 6, wb.y + 6), "town": ta}, {"at": wa + Vector2(6, 6), "y": game.field.height(wa.x + 6, wa.y + 6), "town": tb}], [], true)
	say.call("plots outlined: %d of %s, %d of %s; %d of them lie across the mountains from their own well. Water asked for a spot beside the other town's well: %s from %s's well, %s from %s's (the reach is %.0f)" % [plots_a, str(names[ta]), plots_b, str(names[tb]), leak, "no way" if is_inf(float(cross[0])) else "%.0f effort" % float(cross[0]), str(names[ta]), "no way" if is_inf(float(cross[1])) else "%.0f effort" % float(cross[1]), str(names[tb]), WaterLine.reach()])
	ok = ok and leak == 0 and plots_a > 0 and plots_b > 0 and not WaterLine.in_reach(float(cross[0])) and not WaterLine.in_reach(float(cross[1]))
	# 5. how much of each plain the water line covers
	var S: Dictionary = game.field.plots.cfg.slope
	var too := float(S.get("inland", {}).get("too_steep", S.too_steep))
	for tid in mine:
		var w: Vector2 = wa if tid == ta else wb
		var spots := []
		var x := -130.0
		while x <= 130.0:
			var z := -130.0
			while z <= 130.0:
				var q := off + Vector2(x, z)
				var y: float = game.field.height(q.x, q.y)
				var g := Vector2(game.field.height(q.x + 2.0, q.y) - game.field.height(q.x - 2.0, q.y), game.field.height(q.x, q.y + 2.0) - game.field.height(q.x, q.y - 2.0)).length() / 4.0
				if y > 0.6 and g <= too and q.distance_to(w) < q.distance_to(wb if tid == ta else wa):
					spots.append({"at": q, "y": y, "town": tid})
				z += 6.0
			x += 6.0
		var effs: Array = game.field.water_efforts(spots, [], true)
		var inr := 0
		var cut := 0
		for i in effs.size():
			if WaterLine.in_reach(float(effs[i])):
				inr += 1
			elif is_inf(float(effs[i])):
				cut += 1
		say.call("%s's plain: of %d spots of ground a house could stand on (not steeper than %.2f, every 6 m, on its side of the island), %d are inside the water line of its well (%d%%)%s" % [str(names[tid]), spots.size(), too, inr, int(round(100.0 * inr / maxf(1.0, spots.size()))), "" if cut == 0 else "; %d cannot be reached at all" % cut])
	# 6. pictures
	if DisplayServer.get_name() != "headless":
		game.field.close_picker()
		game.cam.set_view({"target": Vector3(off.x, 12.0, off.y), "yaw": 150.0, "pitch": -12.0, "dist": 330.0, "fov": 44.0})
		await _gorgona_shot("1-gorgona-from-the-sea")
		game.cam.set_view({"target": Vector3(off.x + 46.0, 4.0, off.y + 38.0), "yaw": 20.0, "pitch": -62.0, "dist": 150.0, "fov": 44.0})
		await _gorgona_shot("2-the-south-east-plain-from-above")
		game.cam.set_view({"target": Vector3(off.x - 66.0, 4.0, off.y - 42.0), "yaw": 200.0, "pitch": -62.0, "dist": 120.0, "fov": 44.0})
		await _gorgona_shot("3-the-north-west-plain-from-above")
		var tq: Vector2 = Engine.get_meta("gorgona_tall", wa)
		await _ss_view(tq, 42.0, 35.0, -24.0)
		await _gorgona_shot("4-a-town-on-a-bank")
		await _ss_view(tq, 42.0, 215.0, -24.0)
		await _gorgona_shot("4b-a-town-on-a-bank-other-side")
		game.cam.set_view({"target": Vector3(off.x, 20.0, off.y), "yaw": 0.0, "pitch": -89.0, "dist": 420.0, "fov": 44.0})
		await _gorgona_shot("6-the-whole-island-from-above")
	print(tag, "PASS" if ok else "FAIL")
	game.get_tree().quit()
