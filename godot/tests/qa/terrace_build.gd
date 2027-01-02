extends "res://tests/qa/terrace_tool.gd"
## Part N (27 Dec 2026), Adam's feedback on v1.455: cart roads on terraces (N20), one stone where a lane's wall meets a terrace's (N19), a terrace built stone by
## stone and begun before its stone is there (N17). All with real clicks.
##   --play --plotdraw --askplots --qa=res://tests/qa/terrace_build.gd --do=road,free,stones,laid,short,film --out=DIR [--nopics]   (road and free need --spot=84,20: the usual place is not steep enough to be refused)
## Lines begin with "Tool"; the last says how many were not right.
var bad := 0


func check(yes: bool, what: String) -> void:
	bad += 0 if yes else 1
	print("Tool: %s: %s" % ["right" if yes else "NOT RIGHT", what])


func _shot(name: String) -> void:
	if QA.has("nopics"):
		return
	await _pic(name)


## The Cart road tool, by its button.
func _cart() -> void:
	if not (f.tool == "draw" and f.cart_mode):
		await _frames(6)
		if f.tool != "draw":                                   # DEMO-ICONS1: Cart road is a choice inside Roads
			await P._in_click((f.game_ui.tool_buttons["draw"] as Control).get_global_rect().get_center())
			await _frames(6)
		await P._in_click((f.game_ui.find_child("Tool_cart", true, false) as Control).get_global_rect().get_center())
		await _frames(6)
	check(f.tool == "draw" and f.cart_mode, "the Cart road tool is in hand")


## A spot in the middle of the flat above the line K, `s` metres along from the middle.
func _flat_at_(K: int, s: float, share := 0.55) -> Vector2:
	var p := _on(K, s)
	for i in 600:
		if Terraces.hill(0, p) >= (K + share) * Terraces.H:
			break
		p += Terraces.grad(0, p).normalized() * 0.03
	return p


# ---- N20: a cart road along a slope that is too steep; a terrace; the same road
func _do_road() -> void:
	_quick(true)
	await _town([])
	Towns.book(0).stock["stone"] = 900
	var K: int = Terraces.snap(spot).K
	var road := []
	for s in [-10.0, 0.0, 10.0]:
		road.append(_flat_at_(K, s))
	var had: int = f.plots.paths.size()
	await _cart()
	await _cam(spot, 60, -42, 62)
	print("Tool: how steep there: ", road.map(func(p): return snappedf(CartRoads.ground(p).y, 0.01)))
	await P._in_move(P._in_at(road[1]))
	await _frames(2)
	print("Tool: the game says: ", f.note)
	check(CartRoads.klass(road[1]) == 3 and f.note != "", "on the bare slope the ground is red and the road cannot begin")
	await _shot("road_1_before")
	await P._in_click(P._in_at(road[1]))
	check(f.drawing.is_empty(), "a click there adds nothing")
	await _tool("terrace")
	await _wall(K, -17.0, 17.0)
	await _finish_walls()
	await _cart()
	print("Tool: the shading brought up to date in %.1f ms" % f.cart_shade.last_ms)
	await _cam(spot, 60, -42, 62)
	check(CartRoads.klass(road[1]) == 1, "on the terrace it is green")
	for k in road.size():
		await P._in_click(P._in_at(road[k]))
		check(f.drawing.size() == k + 1, "click %d is taken: %s" % [k + 1, f.note])
	await P._in_move(P._in_at(road[2]))
	await _shot("road_2_after")
	await P._in_key(KEY_ENTER)
	await _frames(6)
	check(f.plots.paths.size() == had + 1 and bool(f.plots.paths[-1].cart), "Enter makes the cart road")
	if f.plots.paths.size() > had:
		var ys: PackedFloat32Array = f.lane_ys[-1]
		var most := 0.0
		for y in ys:
			most = maxf(most, absf(y - (K + 1) * Terraces.H))
		check(most < 0.1, "it lies on the flat (at most %.2f m off)" % most)
	var w: Dictionary = Terraces.walls[0]
	f.set_tool("select")
	check(f.terraces().holds(w) != "", "the terrace cannot be pulled down: %s" % f.terraces().holds(w))
	check(not f.terraces().pull_down(w) and Terraces.walls.size() == 1, "and it stays")
	await _shot("road_3_road")
	# straight over its wall
	await _cart()
	await P._in_click(P._in_at(road[1]))
	var down := _on(K, 0.0) - Terraces.grad(0, _on(K, 0.0)).normalized() * 1.5
	await P._in_move(P._in_at(down))
	await _frames(2)
	print("Tool: over the wall the game says: ", f.note)
	check(str(f.note).contains("terrace wall"), "over its wall: it says why not")
	await P._in_key(KEY_ESCAPE)
	await P._in_key(KEY_ESCAPE)


# ---- N19: a terrace, then a road past its end, another right across it, and one that runs along the wall and leaves it at a small angle
func _do_stones() -> void:
	_quick(true)
	await _town([])
	Towns.book(0).stock["stone"] = 900
	var K: int = Terraces.snap(spot).K
	await _tool("terrace")
	await _cam(spot, 60, -60, 70)
	await _wall(K, -14.0, 14.0)
	await _finish_walls()
	f.set_tool("select")
	var up := Terraces.grad(0, _on(K, 0.0)).normalized()
	var views := {"end": [_on(K, -15.0), -14.0], "across": [_on(K, 7.0), 0.0]}
	_bare(true)
	for v in views:
		await _cam(views[v][0], rad_to_deg(atan2(-up.x, -up.y)) + float(views[v][1]), -34, 17)
		await _shot("stones_%s_0" % v)
	_bare(false)
	await _tool("draw")
	await _cam(spot, 60, -60, 90)
	var past := [_on(K, -19.0) - up * 14.0, _on(K, -18.5) - up * 3.0, _on(K, -19.0) + up * 9.0]
	for p in past:
		await P._in_click(P._in_at(p))
	await P._in_key(KEY_ENTER)
	await _frames(4)
	print("Tool: ", f.note)
	for p in [_on(K, 8.0) - up * 10.0, _on(K, 7.0) + up * 9.0]:
		await P._in_click(P._in_at(p))
	await P._in_key(KEY_ENTER)
	await _frames(4)
	for p in [_on(K, -15.5) + up * 5.0, _on(K, -9.0) + up * 2.0, _on(K, -2.0) - up * 0.3, _on(K, 2.0) - up * 3.0]:      # (mend: long on the wall's top edge before it is over its foot)
		await P._in_click(P._in_at(p))
	await P._in_key(KEY_ENTER)
	await _frames(4)
	print("Tool: ", f.note, " lanes: ", f.plots.paths.size())
	f.finish_steps()
	f.set_tool("select")
	f.terrace_view.all_now()
	await _frames(10)
	var W: TerraceWalls = f.terrace_view.walls[0]
	var all := 0
	var out_ := 0
	var short_ := 0
	for bt in W._batches:
		if bt.has("cus") and bt.mm.mesh != TerraceLook.shade():
			for i in bt.xf.size():
				var x: Transform3D = bt.mm.get_instance_transform(i)
				all += 1
				out_ += int(x.origin.y < -40.0)
				short_ += int(x.origin.y > -40.0 and x.basis.x.length() < bt.xf[i].basis.x.length() * 0.99)
	views["along"] = [_on(K, -7.0), -20.0]
	views["along2"] = [_on(K, -7.0), 35.0]
	print("Tool: %d stretches of wall, %d left out, %d made shorter" % [all, out_, short_])
	_bare(true)
	for v in views:
		await _cam(views[v][0], rad_to_deg(atan2(-up.x, -up.y)) + float(views[v][1]), -34, 17)
		await _shot("stones_%s_2after" % v)
	var c := TerraceLook.wall_stone("")                        # (as it was before N19: the ground's face a picture of grey rubble, and the stones gone near a lane)
	m.terrace_mat.shader = load("res://shaders/plaster_tex.gdshader")
	m.terrace_mat.set_shader_parameter("tint", Color(c.r / 0.374, c.g / 0.297, c.b / 0.204).linear_to_srgb())
	m.terrace_mat.set_shader_parameter("gain", 0.72)
	for bt in W._batches:
		bt.erase("cus")
	W._hidden_for = 0
	W.rehide()
	for v in views:
		await _cam(views[v][0], rad_to_deg(atan2(-up.x, -up.y)) + float(views[v][1]), -34, 17)
		await _shot("stones_%s_1before" % v)
	_bare(false)


## The masons are as far as this now (0 to 1 of what is there), without waiting for it.
func _laid_to(w: Dictionary, share: float) -> void:
	var L: Dictionary = w.laying if w.has("laying") else w.site
	var secs := float(L.secs) if w.has("laying") else HarbourSite.day_secs()
	L["t0"] = HarbourSite.now() - secs * share
	for i in 60:
		await _frames(1)
		if not f.terrace_view.busy() and (not Terraces.under_way(w) or absf(TerraceWork.raised(w) - float(w.built)) < 1e-4):
			break
	f.terrace_view.all_now()
	await _frames(2)


## Every wall that has its stone is finished now.
func _finish_walls() -> void:
	f.terraces().done_now()
	f.terrace_view.all_now()
	await _frames(3)


func _stock(n := -1) -> int:
	if n >= 0:
		Towns.book(0).stock["stone"] = n
	return int(Towns.book(0).stock.get("stone", 0))


# ---- N17: enough stone: it is laid stone by stone; a piece joined on to it; Ctrl+Z; a save in the middle
func _do_laid() -> void:
	at_once = false
	_quick(true)
	await _town([])
	_stock(900)
	var K: int = Terraces.snap(spot).K
	var up := Terraces.grad(0, _on(K, 0.0)).normalized()
	var yaw := rad_to_deg(atan2(-up.x, -up.y)) + 18.0
	await _tool("terrace")
	f.terraces().choose("vines")
	await _cam(spot, 60, -60, 70)
	await _wall(K, -14.0, 14.0)
	check(Terraces.walls.size() == 1 and Terraces.under_way(Terraces.walls[0]), "it is begun: " + f.terraces().said)
	var w: Dictionary = Terraces.walls[0]
	check(_stock() == 900 - int(w.paid) and int(w.paid) == 7, "its %d stone is paid" % int(w.paid))
	check(float(w.laying.secs) > 39.0, "it takes %.0f s" % float(w.laying.secs))
	check(str(w.crop) == "" and str(w.next_crop) == "vines" and not Terraces.workable(w), "nothing grows on it yet")
	check(Terraces.wall_at(_flat_at_(K, 0.0)).get("id", 0) == w.id, "a click on its ground finds it")
	print("Tool: card: ", str(f.terraces().card(w)[1]).replace("\n", " / "))
	_bare(true)
	var most := 0.0
	for k in 5:
		var share: float = [0.02, 0.3, 0.55, 0.8, 0.97][k]
		var t := Time.get_ticks_usec()
		await _laid_to(w, share)
		var p := _flat_at_(K, 0.0)
		print("Tool: %d%% laid: %.2f of its ground, in the middle %.2f m up; a step of the ground: %s" % [roundi(share * 100), w.built, PlotField.height(p.x, p.y) - PlotField.bare_height(p.x, p.y), f.terrace_view.last])
		await _cam(_on(K, 0.0), yaw, -34, 27)
		await _shot("laid_%d" % (k + 1))
	_bare(false)
	# what one metre more costs, and a picture in which nothing but the stones moves
	await _laid_to(w, 0.40)
	for k in 3:
		await _laid_to(w, 0.44 + 0.04 * k)
		print("Tool: a metre further: ", f.terrace_view.last)
	var t0 := Time.get_ticks_usec()
	for k in 500:
		w.laying.t0 -= 0.0001
		f.terrace_view._works()
	print("Tool: each picture meanwhile: %.3f ms" % ((Time.get_ticks_usec() - t0) / 500000.0))
	await _laid_to(w, 0.97)
	# a save in the middle of it
	var d = str_to_var(var_to_str(Terraces.to_save()))
	var o: Dictionary = d.walls[0]
	check(o.has("laying") and o.next_crop == "vines" and absf(float(o.built) - float(w.built)) < 1e-6, "a save keeps how far it is")
	await _finish_walls()
	check(Terraces.walls.size() == 1 and not Terraces.at_work and str(Terraces.walls[0].crop) == "vines", "finished: " + f.terraces().said)
	_bare(true)
	await _cam(_on(K, 0.0), yaw, -34, 27)
	await _shot("laid_6")
	_bare(false)
	# a longer one: joined on, with the same crop, and the old part goes on
	await _tool("terrace")
	f.terraces().choose("olives")
	await _cam(spot, 60, -60, 90)
	await _wall(K, -14.0, -30.0)
	check(Terraces.walls.size() == 2 and Terraces.under_way(Terraces.walls[-1]), "joined on: " + f.terraces().said)
	var w2: Dictionary = Terraces.walls[-1]
	check(str(w2.next_crop) == "vines" and str(Terraces.walls[0].crop) == "vines", "it will carry on the vines, and the old part has its own meanwhile")
	check(f.terraces().holds(Terraces.walls[0]) != "", "the old part cannot go now: " + f.terraces().holds(Terraces.walls[0]))
	await _laid_to(w2, 0.5)
	_bare(true)
	await _cam(_on(K, -16.0), yaw, -34, 27)
	await _shot("join_1")
	_bare(false)
	await _finish_walls()
	check(Terraces.walls.size() == 1 and absf(float(Terraces.walls[0].len) - 6.0 - 44.0) < 3.0, "one wall of %.0f m" % (float(Terraces.walls[0].len) - 6.0))
	await _ctrl(KEY_Z)
	await _frames(4)
	check(Terraces.walls.size() == 1 and absf(float(Terraces.walls[0].len) - 34.0) < 3.0, "Ctrl+Z takes the new part away: " + f.terraces().said)
	check(_stock() == 893, "and its stone is back (%d)" % _stock())
	await _shot("laid_8")


# ---- N17: too little stone: begun all the same, the rest day by day
func _do_short() -> void:
	(RealCarry.cfg.live_build as Dictionary)["on"] = false           # (O11 step 6: its days are made by hand, without hours in which somebody could carry; that is tested in build_live_test and harbour_sites)
	at_once = false
	_quick(true)
	await _town([])
	var K: int = Terraces.snap(spot).K
	var up := Terraces.grad(0, _on(K, 0.0)).normalized()
	_stock(4)
	await _tool("terrace")
	f.terraces().choose("olives")
	await _cam(spot, 60, -50, 60)
	await P._in_click(P._in_at(_on(K, -16.0)))
	await P._in_move(P._in_at(_on(K, 16.0)))
	await _frames(12)
	print("Tool: before the click: ", f.note)
	check(str(f.note).contains("You can start it"), "it says that it may be begun")
	await _shot("short_1")
	await P._in_click(P._in_at(_on(K, 16.0)))
	await P._in_press("Terrace_build")
	await _frames(8)
	check(Terraces.walls.size() == 1 and HarbourSite.is_one(Terraces.walls[0]), "begun: " + f.terraces().said)
	var w: Dictionary = Terraces.walls[0]
	print("Tool: stone in store %d, in it %d of %d" % [_stock(), w.site.stone, w.site.price.stone])
	check(_stock() + int(w.site.stone) == 4, "what there was went in, or is kept for the houses")
	check(f.site_list(0).size() == 1 and f.has_site(0), "the town knows of it")
	f.set_tool("select")
	await P._in_click(P._in_at(_flat_at_(K, 0.0)))
	await _frames(6)
	var body = f.picker_box.get_node_or_null("TerraceWords")
	print("Tool: card: ", str(body.text).replace("\n", " / ") if body else "NONE")
	check(body != null and str(body.text).contains("still to come"), "its card says how far it is")
	_stock(0)
	await _shot("short_2")
	f.close_picker()
	# a building, a plot and a lane on its ground
	var here := _flat_at_(K, 0.0)
	print("Tool: a wood store there: ", f.site_under("wood_store", here, Vector2.ZERO, [here + Vector2(-1, -1), here + Vector2(1, -1), here + Vector2(1, 1), here + Vector2(-1, 1)]))
	check(f.site_under("wood_store", here, Vector2.ZERO, [here + Vector2(-1, -1), here + Vector2(1, -1), here + Vector2(1, 1), here + Vector2(-1, 1)]) != "", "no building on its ground")
	await _tool("draw")
	for p in [_on(K, 0.0) - up * 12.0, _on(K, 0.0) + up * 14.0]:
		await P._in_click(P._in_at(p))
	await P._in_key(KEY_ENTER)
	await _frames(4)
	if f.plots.paths.is_empty():
		print("Tool: a lane over it is refused: ", f.note)
		await P._in_key(KEY_ESCAPE)
	else:
		var over := 0
		for p in f.plots.lines[-1].pts:
			over += 1 if Terraces.on_works(p) else 0
		check(over == 0, "a lane goes round it (%d points on it)" % over)
	f.finish_steps()
	f.set_tool("select")
	# the days
	var days := 0
	var was := int(w.site.stone)
	while HarbourSite.is_one(w) and days < 12:
		_stock(_stock() + 3)
		f.harbour_sites_day()
		days += 1
		if HarbourSite.is_one(w):
			check(int(w.site.stone) >= was, "day %d: %d of %d stone; %s" % [days, w.site.stone, w.site.price.stone, w.site.why])
			was = int(w.site.stone)
			await _laid_to(w, 1.0)
			if days == 2:
				await _cam(_on(K, 0.0), rad_to_deg(atan2(-up.x, -up.y)) + 18.0, -34, 27)
				await _shot("short_3")
	check(w.has("laying"), "after %d days all of it is there" % days)
	var still := float(w.built)
	check(still > 0.0 and still < 1.0, "the last stones are still to be laid (%.2f of the ground)" % still)
	w.laying.t0 -= 1000.0
	f.harbour_sites_day()                                     # (time that passes without a picture: the day's end finishes it)
	await _frames(4)
	f.terrace_view.all_now()
	check(not Terraces.at_work and Terraces.walls.size() == 1 and str(Terraces.walls[0].crop) == "olives", "finished and planted")
	# begun and given up
	_stock(4)
	await _tool("terrace")
	await _cam(_on(K + 2, -26.0), 60, -60, 60)
	await _wall(K + 2, -34.0, -18.0)
	check(Terraces.at_work, "another: " + f.terraces().said)
	await _ctrl(KEY_Z)
	await _frames(4)
	check(not Terraces.at_work and _stock() == 4, "Ctrl+Z gives all of it back (%d)" % _stock())
	await _wall(K + 2, -34.0, -18.0)
	f.set_tool("select")
	var in_it := int(Terraces.walls[-1].site.get("stone", 0)) if Terraces.at_work else -1
	f.terraces().pull_down(Terraces.walls[-1])
	await _frames(4)
	check(in_it >= 0 and not Terraces.at_work and Terraces.walls.size() == 1 and _stock() == 2, "pulled down unfinished, half its stone back (%d): %s" % [_stock(), f.terraces().said])


# ---- N20: straight after "The terrace wall is finished" its ground is free for houses, lanes and cart roads, also where they were tried before. Nothing is refreshed by hand.
## The game goes on by itself until no wall is being built, then `more` pictures.
func _by_itself(more := 20) -> void:
	f.set_speed("fastest")
	var since := Time.get_ticks_msec()
	while Terraces.at_work and Time.get_ticks_msec() - since < 90000:
		await _frames(1)
	await _frames(more)
	f.set_speed("paused")
	check(not Terraces.at_work, "finished: %s" % f.terraces().said)


## Houses planned with the Plots tool on the flat above the line K; the shape is taken away again.
func _houses_on(K: int) -> int:
	await _tool("zone")
	for q in [[-12, 3.5], [12, 3.5], [12, 12], [-12, 12]]:
		var b := _on(K, q[0])
		await P._in_click(P._in_at(b + Terraces.grad(0, b).normalized() * float(q[1])))
		await _frames(2)
	await P._in_key(KEY_ENTER)
	await _frames(6)
	return _planned().size()


func _do_free() -> void:
	at_once = false
	_quick(true)
	for quiet in [false, true]:                                # (quiet: the day's work finishes it)
		var how := " (at the day's end)" if quiet else ""
		# houses; a well near by, and no lane
		await _town([], false)
		_stock(900)
		Growth.speed = "paused"
		var K: int = Terraces.snap(spot).K
		var b := _on(K, 0.0)
		f.place_service("fountain", b + Terraces.grad(0, b).normalized() * 24.0)
		f.refresh()
		f.finish_steps()
		await _tool("terrace")
		await _cam(spot, 60, -60, 90)
		await _wall(K, -17.0, 17.0)
		await P._in_key(KEY_ESCAPE)
		var before := await _houses_on(K)                       # (one may find room beside it)
		check(_planned().all(func(h) -> bool: return not Terraces.on_works(h.c)), "no houses on it while it is being built: %s" % f.note)
		await P._in_key(KEY_ESCAPE)
		await P._in_key(KEY_ESCAPE)
		await _ended(quiet)
		var n := await _houses_on(K) - before
		check(n > 1, "%d more houses planned on the finished terrace%s: %s" % [n, how, f.note])
		await P._in_key(KEY_ESCAPE)
		# a lane tried over it while it was being built, then a lane and a cart road along its flat
		await _town([[Vector2(70, -30), Vector2(110, -20)]])
		_stock(900)
		Growth.speed = "paused"
		K = Terraces.snap(spot).K
		await _tool("terrace")
		await _cam(spot, 60, -60, 90)
		await _wall(K, -17.0, 17.0)
		var road := []
		for s in [-10.0, 0.0, 10.0]:
			road.append(_flat_at_(K, s))
		await _tool("draw")
		await P._in_click(P._in_at(road[0]))
		await P._in_move(P._in_at(road[2]))
		await _frames(4)
		await P._in_key(KEY_ESCAPE)
		await P._in_key(KEY_ESCAPE)
		await _ended(quiet)
		await _tool("draw")
		var r: Dictionary = f._route_round([road[0], road[2]])
		check(int(r.round) == 0 and (r.bad as Array).is_empty(), "a lane runs straight over it%s" % how)
		await P._in_key(KEY_ESCAPE)
		var had: int = f.plots.paths.size()
		await _cart()
		for p in road:
			await P._in_click(P._in_at(p))
			await _frames(2)
		check(f.drawing.size() == 3, "a cart road along its flat is taken%s: %s" % [how, f.note])
		await P._in_key(KEY_ENTER)
		await _frames(6)
		check(f.plots.paths.size() == had + 1, "and made")


## The wall that is being built is finished: by the game's own pictures, or in the day's work.
func _ended(quiet: bool) -> void:
	if not quiet:
		await _by_itself()
		return
	for w in Terraces.walls:
		if w.has("laying"):
			w.laying.t0 -= 1000.0
	f._sites_due = true                                       # (as at the end of a day: field_daily.gd)
	f.refresh(false, true)
	await _frames(20)
	check(not Terraces.at_work, "finished in the day's work")
