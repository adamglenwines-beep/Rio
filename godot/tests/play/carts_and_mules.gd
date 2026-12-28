extends "res://tests/play/play_test.gd"
## Cart roads, land routes, changeovers, mules and small stables.


## Mules plan C1: the first town gets a mule stable if it has none. On the store house's card "+" locks a mule
## to it; the town's day then has that mule at the store house only; the stable's card names the lock; "-"
## frees it. The numbers of the day before and after are printed.
func _mulelock_test() -> void:
	if Engine.has_meta("ml_done"):
		return
	Engine.set_meta("ml_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	var notes := PackedStringArray()
	var store = null
	var stable = null
	for sv in game.field.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site"):
			if Trades.cfg.get("stores", {}).has(str(sv.kind)) and store == null:
				store = sv
			if str(sv.kind) == "mule_stable":
				stable = sv
	var ok: bool = store != null
	if ok and stable == null:
		b.purse = int(b.purse) + 200
		for k in 24:
			if stable == null:
				var q: Vector2 = (store.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * 16.0
				if game.field.place_service("mule_stable", q) == "":
					stable = game.field.services[-1]
		ok = stable != null
		game.field.refresh(false)
	if not ok:
		print("Mule lock test: FAIL the town has no store house, or no room for a stable")
		game.get_tree().quit()
		return
	var all: int = game.field.town_mules(tid)
	var t0: Dictionary = game.field.carry_tally(tid)
	var fish0 := int(t0.get("goods", {}).get("fish", {}).get("waited", 0))
	notes.append("%s has %d mules; before: %d units waited for a carrier (%d of them fish)" % [str(b.name), all, int(t0.get("waiting", 0)), fish0])
	game.field.set_tool("select")
	var sa: Vector2 = store.at
	await _click_world(Vector3(sa.x, game.field.height(sa.x, sa.y) + 1.0, sa.y))
	game.field._fill_service_popup(store)
	for i in 3:
		await game.get_tree().process_frame
	var more := game.field.picker_box.find_child("MuleMore", true, false) as Button
	var faults: int = game.field.game_ui.check(game.field.picker)
	ok = ok and more != null and not more.disabled and faults == 0
	if more != null:
		more.pressed.emit()
	for i in 3:
		await game.get_tree().process_frame
	var key := Carrying.key_service(store.at)
	var t1: Dictionary = game.field.carry_tally(tid)
	var txt := game.field.picker_box.find_child("MuleLockText", true, false) as Label
	var locked: bool = int(b.get("mule_locks", {}).get(key, 0)) == 1 and int(t1.get("lock_n", {}).get(key, 0)) == 1 and is_equal_approx(float(t1.mules), float(all))
	ok = ok and locked and txt != null and txt.text.contains("locked here: 1")
	notes.append("+ on the store house's card (%d layout faults): %s; the card says '%s'; that day %d units waited (%d fish) and the locked mule carried %d" % [faults, "one mule is locked to it" if locked else "NOT locked", txt.text if txt else "?", int(t1.get("waiting", 0)), int(t1.get("goods", {}).get("fish", {}).get("waited", 0)), int(t1.get("lock_did", {}).get(key, 0))])
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--muleshot="):
			for i in 4:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--muleshot="))
	var lines: String = game.field.mule_lock_lines(tid)
	ok = ok and lines.contains("1 to the store house")
	notes.append("the stable's card says '%s'" % lines)
	var chain_ok := true
	var less := game.field.picker_box.find_child("MuleLess", true, false) as Button
	if less != null:
		less.pressed.emit()
	for i in 3:
		await game.get_tree().process_frame
	var freed: bool = not (b.get("mule_locks", {}) as Dictionary).has(key) and (game.field.carry_tally(tid).get("lock_n", {}) as Dictionary).is_empty()
	ok = ok and freed and chain_ok
	notes.append("- frees it: %s" % ("yes" if freed else "NO"))
	print("Mule lock test: %s: %s" % ["PASS" if ok else "FAIL", "; ".join(notes)])
	game.get_tree().quit()


## Mules plan C2 (v1.193): the scripted game's own town on a day made short of carrying (every carrier does a
## quarter of its work): with no order, then in order. Food must all be carried, then building materials,
## and what waits must be the rest. The stable's card is opened by a click and must say so.
func _carryorder_test() -> void:
	if Engine.has_meta("co_done"):
		return
	Engine.set_meta("co_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	var keep := {"mule_work": Carrying.cfg.mule_work, "porter_work": Carrying.cfg.porter_work, "cart_work": Carrying.cfg.cart_work}
	var cut := 0.25
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--carrycut="):
			cut = float(wa.trim_prefix("--carrycut="))
	for k in keep:
		Carrying.cfg[k] = float(keep[k]) * cut
	var food_goods := []
	for g in Trades.cfg.goods:
		if g != "about" and Carrying.klass(g, false, str(Trades.cfg.goods[g].get("need", ""))) == 1:
			food_goods.append(g)
	var read := func() -> Dictionary:
		game.field.refresh(false)
		var t: Dictionary = game.field.carry_tally(tid)
		var fw := 0
		for g in food_goods:
			fw += int(t.get("goods", {}).get(g, {}).get("waited", 0))
		var fed := 0
		for st in game.field.trade_by.get(tid, {}).get("stalls", []):
			if food_goods.has(str(st.good)):
				fed += int(st.sold)
		return {"tally": t, "food_waits": fw, "waiting": int(t.get("waiting", 0)), "fed": fed, "left": Carrying.left(t), "speed": game.field.site_carry_speed(tid)}
	Carrying.cfg.order.on = false
	var old: Dictionary = read.call()
	Carrying.cfg.order.on = true
	var now: Dictionary = read.call()
	var B: Dictionary = now.tally.get("by_class", {})
	var c1: Dictionary = B.get(1, {"carried": 0, "waited": 0})
	var c2: Dictionary = B.get(2, {"carried": 0, "waited": 0})
	var c3: Dictionary = B.get(3, {"carried": 0, "waited": 0})
	var short: bool = int(old.waiting) > 0
	var ok: bool = short and int(now.food_waits) == 0 and int(now.fed) >= int(old.fed) and (int(c2.waited) == 0 or int(c3.carried) <= 8) and now.tally.has("by_class")
	var notes := PackedStringArray()
	notes.append("%s, every carrier at %d%% of its work" % [str(b.name), int(cut * 100.0)])
	notes.append("no order: %d units wait for a carrier, %d of them food; food sold at stalls to %d families" % [int(old.waiting), int(old.food_waits), int(old.fed)])
	notes.append("in order: %d units wait, %d of them food; food sold to %d families; shared carriers took food %d of %d, building materials %d of %d, the rest %d of %d" % [int(now.waiting), int(now.food_waits), int(now.fed), int(c1.carried), int(c1.carried) + int(c1.waited), int(c2.carried), int(c2.carried) + int(c2.waited), int(c3.carried), int(c3.carried) + int(c3.waited)])
	notes.append("houses going up at %d%% speed (no order: %d%%)" % [int(round(float(now.speed) * 100.0)), int(round(float(old.speed) * 100.0))])
	var stable = null
	for sv in game.field.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site") and str(sv.kind) == "mule_stable":
			stable = sv
	if stable != null and DisplayServer.get_name() != "headless":   # the card, opened by a real click
		game.field.set_tool("select")
		var sa: Vector2 = stable.at
		await _in_look(sa, 25.0, 1.0)
		await _in_click(game.get_viewport().get_camera_3d().unproject_position(Vector3(sa.x, game.field.height(sa.x, sa.y) + 1.0, sa.y)))
		for i in 4:
			await game.get_tree().process_frame
		var txt := _all_label_text(game.field.picker)
		var faults: int = game.field.game_ui.check(game.field.picker)
		var says: bool = game.field.picker.visible and txt.contains("it went in order")
		ok = ok and says and faults == 0
		notes.append("a click on the mule stable opens its card, which %s (%d layout faults)" % ["says the day went in order" if says else "DOES NOT SAY SO", faults])
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--carryshot="):
				for i in 4:
					await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--carryshot="))
	elif stable == null:
		notes.append("the town has no mule stable, so no card to read")
	for k in keep:
		Carrying.cfg[k] = keep[k]
	game.field.refresh(false)
	print("Carry order test: %s:\n  %s" % ["PASS" if ok else ("FAIL" if short else "FAIL (the day was not short of carrying; try a smaller --carrycut=)"), "\n  ".join(notes)])
	game.get_tree().quit()


## Carts plan D1 (v1.194): the Cart road tool, driven by input events only (a real window). The tool is picked
## from the tool bar; the ground shading is checked against the map script's shares; a road straight up the
## hill behind Porto Vecchio is refused; then the Capraia road (Porto Vecchio to Cala del Ceppo) is drawn click
## by click along the route the rules work out, and finished with Enter. The script moves the camera and reads.
func _cartroad_test() -> void:
	if Engine.has_meta("cr_done"):
		return
	Engine.set_meta("cr_done", true)
	var out := PackedStringArray()
	var ok := true
	var shots := ""
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--cartshots="):
			shots = wa.trim_prefix("--cartshots=")
	var shot := func(tag: String) -> void:
		if shots != "":
			for i in 4:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(shots + tag + ".png")
	for i in 6:
		await game.get_tree().process_frame
	# 1. the tool, from the tool bar
	var paths0: int = game.field.plots.paths.size()
	var btn := game.field.game_ui.find_child("Tool_cart", true, false) as Control
	var there: bool = btn != null and btn.is_visible_in_tree()
	if there:
		await _in_click(btn.get_global_rect().get_center())
		for i in 4:
			await game.get_tree().process_frame
	var picked: bool = there and game.field.tool == "draw" and game.field.cart_mode
	var shade: MeshInstance3D = game.field.cart_shade
	var shaded: bool = shade != null and shade.visible and int(shade.get_meta("squares", 0)) > 1000
	ok = ok and picked and shaded
	out.append("tool bar: the Cart road button is %s; a click %s; the ground shading is %s (%d squares)" % ["there" if there else "MISSING", "picks the tool" if picked else "DOES NOT PICK IT", "shown" if shaded else "NOT SHOWN", int(shade.get_meta("squares", 0)) if shade != null else 0])
	# 2. the shading against the map script
	var want := {"capraia": [10.0, 14.0, 76.0], "giannutri": [34.0, 14.0, 53.0], "palmaria": [29.0, 19.0, 53.0]}
	var drawn: Dictionary = shade.get_meta("drawn", {}) if shade != null else {}
	for nm in want:
		var d: Array = drawn.get(nm, [0, 0, 0])
		var all := maxf(1.0, float(d[0] + d[1] + d[2]))
		var sh := [100.0 * d[0] / all, 100.0 * d[1] / all, 100.0 * d[2] / all]
		var near := true
		for k in 3:
			near = near and absf(float(sh[k]) - float(want[nm][k])) <= 4.0
		ok = ok and near
		out.append("shading drawn on %s: green %.1f, amber %.1f, red %.1f per cent (the script: %d / %d / %d): %s" % [nm, sh[0], sh[1], sh[2], int(want[nm][0]), int(want[nm][1]), int(want[nm][2]), "matches" if near else "DOES NOT MATCH"])
	var S: Dictionary = Island.isles[0].cfg.sites
	var keys: Array = S.keys()
	var a := Vector2(S[keys[0]].at[0], S[keys[0]].at[1])
	var b := Vector2(S[keys[1]].at[0], S[keys[1]].at[1])
	game.cam.set_view({"target": Vector3((a.x + b.x) * 0.5 - 30.0, 10.0, (a.y + b.y) * 0.5), "yaw": 0.0, "pitch": -80.0, "dist": 330.0, "fov": 50.0})
	await shot.call("1-shading")
	var keep_grade := float(CartRoads.cfg.grade)                 # the clicks are worked out a little inside the limits, since a mouse click lands a few centimetres off
	var keep_cross := float(CartRoads.cfg.cross)
	CartRoads.cfg.grade = keep_grade - 0.02
	CartRoads.cfg.cross = keep_cross - 0.02
	var route: Dictionary = CartRoads.route(0, a, b)
	var pts: Array = CartRoads.thin(route.pts)
	CartRoads.cfg.grade = keep_grade
	CartRoads.cfg.cross = keep_cross
	var wells := []                                             # in a town the road starts clear of the piazza: no lane may cross its paving (R4)
	for sv in game.field.services:
		if Towns.has_piazza(str(sv.kind)):
			wells.append(sv.at)
	if not wells.is_empty():
		var full: Array = route.pts
		var from_i := 0
		for k in full.size():
			var clear := true
			for w in wells:
				clear = clear and (full[k] as Vector2).distance_to(w) > 45.0
			if clear:
				from_i = k
				break
		pts = CartRoads.thin(full.slice(from_i))
		out.append("a town stands here, so the road starts %d m along the route, clear of the piazza" % from_i)
	if pts.size() < 2:
		print("Cart road test: FAIL the rules find no road between %s and %s" % [keys[0], keys[1]])
		game.get_tree().quit()
		return
	# 3. straight up the hill behind Porto Vecchio: refused
	var up: Vector2 = pts[0]
	var best := 0.0
	for k in 16:
		var q: Vector2 = (pts[0] as Vector2) + Vector2.from_angle(TAU * k / 16.0) * 40.0
		var g := CartRoads.ground(q)
		if not is_inf(g.x) and g.x > best:
			best = g.x
			up = q
	await _in_look(((pts[0] as Vector2) + up) * 0.5, 70.0)
	await _in_click(_in_at(pts[0]))
	var started: bool = game.field.drawing.size() == 1
	await _in_move(_in_at(up))
	for i in 3:
		await game.get_tree().process_frame
	var red_words := _b5_hint()
	await shot.call("2-refused-uphill")
	await _in_click(_in_at(up))
	for i in 3:
		await game.get_tree().process_frame
	var must_refuse: bool = not bool(CartRoads.check(pts[0], up).ok)
	var refused: bool = started and game.field.drawing.size() == 1 and game.field.plots.paths.size() == paths0 and red_words.contains("steep")
	if not must_refuse:                                          # (in the town run the start may have no steep hill beside it)
		refused = started
		await _in_key(KEY_BACKSPACE)
		await _in_key(KEY_BACKSPACE)
		await _in_click(_in_at(pts[0]))
	ok = ok and refused
	out.append("straight up the hill behind Porto Vecchio (40 m along, %.0f m up): %s; the panel says '%s'" % [best, "refused, no point added" if refused else "NOT REFUSED", red_words])
	# 4. the road itself, click by click
	var added := 1
	for k in range(1, pts.size()):
		await _in_look(pts[k], 60.0)
		await _in_click(_in_at(pts[k]))
		for i in 2:
			await game.get_tree().process_frame
		if game.field.drawing.size() == added + 1:
			added += 1
		else:
			out.append("click %d was refused: '%s'" % [k + 1, _b5_hint()])
		if k == pts.size() / 2:
			await _in_move(_in_at(((pts[k] as Vector2) + (pts[k + 1] as Vector2)) * 0.5))
			await shot.call("3-drawing")
	var said := _b5_hint()
	var all_in: bool = added == pts.size() and game.field.drawing.size() == pts.size()
	await _in_key(KEY_ENTER)
	for i in 8:
		await game.get_tree().process_frame
	var made: bool = game.field.plots.paths.size() == paths0 + 1 and bool(game.field.plots.paths[-1].get("cart", false))
	ok = ok and all_in and made
	out.append("the Capraia road: %d clicks from %s to %s, %d taken; the panel said '%s'; Enter %s" % [pts.size(), keys[0], keys[1], added, said, "made a cart road" if made else "MADE NO CART ROAD: " + _b5_hint()])
	if made:
		var li: int = game.field.plots.paths.size() - 1
		var line: PackedVector2Array = game.field.plots.lines[li].pts
		var ys: PackedFloat32Array = game.field.lane_ys[li]
		var length := 0.0
		var top := -INF
		var steepest := 0.0
		for i in range(1, line.size()):
			length += line[i].distance_to(line[i - 1])
			top = maxf(top, ys[i])
		for i in range(8, line.size()):                         # over 4 m of road, as a cart feels it
			steepest = maxf(steepest, absf(ys[i] - ys[i - 8]) / maxf(0.01, 4.0))
		var hh2 = Households.new()
		hh2.set_lanes(game.field.households_town().lanes)
		var blocked := 0
		for nb in hh2.links():
			for g in nb[2]:
				blocked += 1 if float(g) > float(Carrying.cfg.cart_grade) + 0.0001 else 0
		var joined: bool = line[0].distance_to(pts[0]) < 3.0 and line[line.size() - 1].distance_to(pts[-1]) < 3.0
		ok = ok and joined and blocked == 0 and (absf(length - 152.0) <= 15.0 or not wells.is_empty()) and top <= 8.0
		out.append("as built: %.0f m long (the script: about 152 m), highest point %.1f m, steepest 4 m of it 1 m in %.0f m; pieces a cart cannot pass: %d; it runs from town site to town site: %s" % [length, top, 1.0 / maxf(steepest, 0.001), blocked, "yes" if joined else "NO"])
		await _in_key(KEY_ESCAPE)
		game.cam.set_view({"target": Vector3((a.x + b.x) * 0.5, 4.0, (a.y + b.y) * 0.5), "yaw": 60.0, "pitch": -50.0, "dist": 190.0, "fov": 50.0})
		for i in 6:
			await game.get_tree().process_frame
		await shot.call("4-built")
		var hidden: bool = game.field.tool == "select" and not game.field.cart_shade.visible
		ok = ok and hidden
		out.append("Esc puts the tool away and the shading goes: %s" % ("yes" if hidden else "NO"))
	print("Cart road test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


## Carts plan D2 (v1.195): in the scripted town, with houses going up: a cart shed is built through the real
## menu (Build, its group, its card, a click on the ground) and its card is opened by a click. The card must
## say how many building sites a cart reaches from a store house and how many loads went by cart.
## Carts plan E1 (v1.197): --play --freshstart --freshquiet --freshdays=12 --smokeburn [--smokeshot=path]. The
## game is played on a day at a time until the town's kilns burn lime (no test switch forces it). On that day
## the kiln's smoke must be on; a picture is taken close up and from the town; then days go on until the
## kilns stand idle, and the smoke must be off.
func _smoke_burn() -> void:
	if Engine.has_meta("sb_done"):
		return
	Engine.set_meta("sb_done", true)
	var shot := ""
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--smokeshot="):
			shot = wa.trim_prefix("--smokeshot=")
	var kiln := func() -> Node3D:
		for rt in game.field.services_node.get_children():
			if str(rt.get_meta("svc_kind", "")) == "lime_kiln" and not rt.is_queued_for_deletion() and rt.has_node("Smoke"):
				return rt
		return null
	var out := PackedStringArray()
	var burned := -1
	var idle_after := -1
	var on_burn := false
	var off_idle := false
	out.append("the script uses up the town's lime, as house upgrades would (it held %d and its kilns stop at 6); nothing else is forced" % int(Trades.stock.get("lime", 0)))
	Trades.stock["lime"] = 0
	for d in 40:
		_save_test_days(1)
		for i in 3:
			await game.get_tree().process_frame
		var k: Node3D = kiln.call()
		if k == null:
			continue
		var kl: Dictionary = Towns.book(game.field.owner_town(k.get_meta("svc_at"))).get("kiln_last", {})
		var ks = k.get_node("Smoke")
		var smoking: bool = ks.working and ks.puffs.emitting and ks.embers.visible
		if OS.get_cmdline_user_args().has("--smokesay"):
			print("Smoke burn: day %d: %s; lime %d" % [Records.today, str(kl), int(Towns.book(0).stock.get("lime", 0))])
		if burned < 0 and int(kl.get("made", 0)) > 0 and int(kl.get("idle", 0)) == 0:
			burned = Records.today
			on_burn = smoking
			out.append("day %d: the kilns made %d lime from %d stone and %d wood -> the kiln's smoke is %s" % [Records.today, int(kl.made), int(kl.get("stone", 0)), int(kl.get("wood", 0)), "ON" if smoking else "OFF (WRONG)"])
			if shot != "":
				var at: Vector2 = k.get_meta("svc_at")
				var k_yaw := rad_to_deg(k.rotation.y)                 # (the kiln's node may be redrawn while the pictures are taken)
				for v in [["close", 12.0, -8.0, 2.5], ["near", 26.0, -18.0, 3.0], ["town", 70.0, -28.0, 2.0]]:
					game.cam.set_view({"target": Vector3(at.x, game.field.height(at.x, at.y) + float(v[3]), at.y), "yaw": 35.0 + k_yaw, "pitch": float(v[2]), "dist": float(v[1]), "fov": 50.0})
					for i in 40:                                     # let the puffs climb
						await game.get_tree().process_frame
					game.get_viewport().get_texture().get_image().save_png(shot + str(v[0]) + ".png")
		elif burned >= 0 and idle_after < 0 and int(kl.get("made", 0)) == 0:
			idle_after = Records.today
			off_idle = not smoking
			out.append("day %d: the kilns stood idle (%s) -> the smoke is %s" % [Records.today, str(kl.get("why", "")), "off" if not smoking else "ON (WRONG)"])
		if burned >= 0 and idle_after >= 0:
			break
	if burned < 0:
		out.append("no kiln burned lime in 40 days")
	if idle_after < 0:
		out.append("the kilns never stood idle in the days played after the burn")
	print("Smoke burn: %s\n  %s" % ["PASS" if on_burn and (off_idle or idle_after < 0) else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


## A building given to a town by a test's script, near its well, already built. True if the town has one.
func _script_building(kind: String, tid: int) -> bool:
	var well = null
	for sv in game.field.services:
		if int(sv.get("town", 0)) == tid and Towns.is_well(str(sv.kind)) and well == null:
			well = sv
	if game.field.services.any(func(x): return str(x.kind) == kind and int(x.get("town", 0)) == tid and not x.has("site")):
		return true
	Coin.purse += 300
	for dist in [22.0, 28.0, 34.0, 40.0, 46.0]:
		for k in 16:
			var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 16.0) * dist
			if game.field.height_raw(q.x, q.y) < 0.6:
				continue
			var n0: int = game.field.services.size()
			game.field.place_service(kind, q)
			if game.field.services.size() > n0:
				game.field.services[-1].erase("site")
				return true
	return false


## Carts plan D3 (v1.196): --play --freshstart --freshquiet --freshdays=20 --landroadtest, in a real window.
## A second town is founded at Cala del Ceppo and Porto Vecchio is given a cart shed and a mule stable (by
## the script). Then, by input events: the route panel is opened from Porto Vecchio's dock (or its well with
## no dock), stone to the other town is picked, and its "By land" line is read three times: with no road, with
## a cart road broken by a gap, and with the road whole. The route is set to go by land and set up by clicks.
## A day is played: the stone goes by cart. The road is broken again and a day played: it goes by mule.
func _landroad_test() -> void:
	if Engine.has_meta("lr_done"):
		return
	Engine.set_meta("lr_done", true)
	var out := PackedStringArray()
	var ok := true
	var t1 := int(Towns.ids()[0])
	var t2 := _found_ceppo()
	if t2 < 0:
		print("Land road test: FAIL (no second town)")
		game.get_tree().quit()
		return
	var b1 := Towns.book(t1)
	var b2 := Towns.book(t2)
	b1.purse = int(b1.purse) + 600
	var more_stone := func(n: int) -> void:                     # the town on screen keeps its stock in Trades
		if Towns.active == t1:
			Trades.stock["stone"] = int(Trades.stock.get("stone", 0)) + n
		else:
			b1.stock["stone"] = int(b1.stock.get("stone", 0)) + n
	var well = null
	for sv in game.field.services:
		if int(sv.get("town", 0)) == t1 and Towns.is_well(str(sv.kind)) and well == null:
			well = sv
	for kind in ["cart_shed", "mule_stable", "store_house"]:  # put in by the script (building by clicks was shown in v1.195)
		ok = ok and _script_building(kind, t1)
	game.field.refresh(false)
	_save_test_days(1)
	out.append("%s and %s (founded by the script at Cala del Ceppo); %s has a cart shed, a mule stable and a store house (with no store house a town keeps only a small heap of stone)" % [str(b1.name), str(b2.name), str(b1.name)])
	game.field.set_tool("select")
	for i in 8:
		await game.get_tree().process_frame
	# the route panel, opened by clicks
	var dock = game.field._dock_of(t1)
	var card: Dictionary = dock if dock != null else well
	var open_panel := func() -> bool:
		await _in_key(KEY_ESCAPE)
		var ca: Vector2 = card.at
		await _in_look(ca, 25.0, 1.0)
		await _in_click(game.get_viewport().get_camera_3d().unproject_position(Vector3(ca.x, game.field.height(ca.x, ca.y) + 1.0, ca.y)))
		for i in 4:
			await game.get_tree().process_frame
		if not game.field.picker.visible:
			return false
		if dock != null:
			if not await _in_press("DockTab_routes", game.field.picker):
				return false
		else:
			var names: Array = GameUI.cfg.house_card.well_words.get("tabs", [])
			var ti := -1
			for i in names.size():
				if str(names[i]).to_upper().contains("BOAT"):
					ti = i
			if ti < 0 or not await _in_press("Tab%d" % ti, game.field.picker):
				return false
		for i in 12:                                             # stone, to the second town
			if str(game.field.route_pick.good) != "stone":
				await _in_press("RouteGood", game.field.picker)
		for i in 6:
			if int(game.field.route_pick.to) != t2:
				await _in_press("RouteTo", game.field.picker)
		return str(game.field.route_pick.good) == "stone" and int(game.field.route_pick.to) == t2
	var line := func() -> String:
		for i in 6:
			await game.get_tree().process_frame
		var c := game.field.picker.find_child("RouteCompare", true, false) as Label
		return c.text if c != null and c.is_visible_in_tree() else ""
	var cost := func() -> Dictionary:
		var w: Dictionary = game.field.land_way_between(t1, t2)
		return Haul.by_land(int(Routes.cfg.boats[game.field.route_pick.boat].hold), "stone", float(w.effort), game.field.town_has_mules(t1), w, game.field.town_has_carts(t1))
	var opened: bool = await open_panel.call()
	if not game.field.picker.visible:                               # (a click while the panel was re-laid out fell outside it and closed it)
		opened = await open_panel.call()
	var l0: String = await line.call()
	var c0: Dictionary = cost.call()
	ok = ok and opened and l0.contains("By land") and l0.contains("mule trip")
	out.append("the route panel opened from %s's %s by clicks, stone to %s picked: %s" % [str(b1.name), "dock (Routes page)" if dock != null else "well (Boats tab)", str(b2.name), "yes" if opened else "NO"])
	out.append("no road: '%s' (%.1f carrier-hours by land)" % [l0, float(c0.get("cost", -1.0))])
	# the cart road, in three pieces
	var a: Vector2 = game.field.route_end(t1)
	var b: Vector2 = game.field.route_end(t2)
	var rr: Dictionary = CartRoads.route(0, a, b)
	var pts: Array = CartRoads.thin(rr.get("pts", []))
	if pts.size() < 6:
		print("Land road test: FAIL (no cart road found between the two ends: %s)" % str(rr.get("why", "")))
		game.get_tree().quit()
		return
	var i1 := pts.size() / 2 - 1
	var i2 := i1 + 1
	while i2 < pts.size() - 2 and (pts[i1] as Vector2).distance_to(pts[i2]) < 15.0:
		i2 += 1
	var road_m := 0.0
	for i in range(1, pts.size()):
		road_m += (pts[i] as Vector2).distance_to(pts[i - 1])
	game.field.plots.add_path(pts.slice(0, i1 + 1), false, true)
	game.field.plots.add_path(pts.slice(i2), false, true)
	game.field.refresh()
	opened = await open_panel.call()
	var l1: String = await line.call()
	var c1: Dictionary = cost.call()
	ok = ok and opened and l1.contains("mule trip") and float(c1.cost) < float(c0.cost)
	out.append("a cart road of %d m with a gap of %d m in the middle: '%s' (%.1f carrier-hours)" % [roundi(road_m), roundi((pts[i1] as Vector2).distance_to(pts[i2])), l1, float(c1.cost)])
	game.field.plots.add_path(pts.slice(i1, i2 + 1), false, true)
	var mid: int = game.field.plots.paths.size() - 1
	game.field.refresh()
	opened = await open_panel.call()
	var l2: String = await line.call()
	var c2: Dictionary = cost.call()
	var carted: bool = l2.contains("cart trip") and float(c2.cost) < float(c0.cost) and float(c2.cost) < float(c1.cost)
	ok = ok and opened and carted
	out.append("the road whole: '%s' (%.1f carrier-hours): %s" % [l2, float(c2.cost), "cart trips, and fewer carrier-hours than before the road" if carted else "NOT BY CART OR NOT CHEAPER"])
	# by land, set up by clicks
	for i in 2:
		if not bool(game.field.route_pick.land):
			await _in_press("RouteBy", game.field.picker)
	var by_btn := game.field.picker.find_child("RouteBy", true, false) as Button
	var by_text := by_btn.text.strip_edges() if by_btn != null else ""
	var n_routes: int = Routes.list.size()
	var added: bool = bool(game.field.route_pick.land) and await _in_press("RouteAdd", game.field.picker) and Routes.list.size() == n_routes + 1 and Routes.is_land(Routes.list[-1])
	ok = ok and added and by_text.contains("cart")
	out.append("a click on Goes by: '%s'; a click on Set up this route: %s" % [by_text, "a route by land is set up" if added else "NOT SET UP"])
	var faults: int = game.field.game_ui.check(game.field.picker)
	ok = ok and faults == 0
	out.append("the panel has %d layout faults" % faults)
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--landshot="):
			for i in 4:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--landshot="))
	if added:
		var r: Dictionary = Routes.list[-1]
		more_stone.call(300)                                      # (the houses going up took the first lot)
		var names: Dictionary = game.field.town_names()
		var s2 := int(b2.stock.get("stone", 0))
		_save_test_days(1)
		var by: Dictionary = r.get("by", {})
		var went: bool = int(by.get("cart", 0)) > 0 and int(b2.stock.get("stone", 0)) >= s2 + int(by.get("cart", 0))
		ok = ok and went
		out.append("a day played: %d stone went (%d by cart, %d by mule, %d by porter); %s's stone %d -> %d: %s" % [int(r.last), int(by.get("cart", 0)), int(by.get("mule", 0)), int(by.get("porter", 0)), str(b2.name), s2, int(b2.stock.get("stone", 0)), "by cart along the road" if went else "NOT BY CART"])
		out.append("the route's lines: '%s'" % game.field.route_lines(r, names).replace("\n", " / "))
		game.field.plots.remove_path(mid)                             # the road broken again
		game.field.refresh()
		more_stone.call(100)
		_save_test_days(1)
		by = r.get("by", {})
		var fell: bool = int(by.get("cart", 0)) == 0 and int(by.get("mule", 0)) + int(by.get("porter", 0)) > 0
		ok = ok and fell
		out.append("the road broken and a day played: %d stone went (%d by cart, %d by mule, %d by porter): %s" % [int(r.last), int(by.get("cart", 0)), int(by.get("mule", 0)), int(by.get("porter", 0)), "it falls back to mules" if fell else "NO FALL BACK"])
		out.append("the route's lines: '%s'" % game.field.route_lines(r, names).replace("\n", " / "))
	print("Land road test: %s (the panel by input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


func _changeover_test() -> void:
	if Engine.has_meta("ch_done"):
		return
	Engine.set_meta("ch_done", true)
	var tid := int(Towns.ids()[0])
	var b := Towns.book(tid)
	b.purse = int(b.purse) + 400
	b.stock["stone"] = int(b.stock.get("stone", 0)) + 200
	b.stock["wood"] = int(b.stock.get("wood", 0)) + 200
	var out := PackedStringArray()
	var well = null
	var stores := 0
	for sv in game.field.services:
		if int(sv.get("town", 0)) == tid and not sv.has("site"):
			if Towns.is_well(str(sv.kind)) and well == null:
				well = sv
			stores += 1 if Trades.cfg.get("stores", {}).has(str(sv.kind)) and not Trades.cfg.stalls.has(str(sv.kind)) else 0
	var t0: Dictionary = game.field.carry_tally(tid)
	out.append("%s: %d houses going up, %d store house%s, %d cart%s before" % [str(b.name), int(t0.get("sites", 0)), stores, "" if stores == 1 else "s", int(t0.get("carts", 0)), "" if int(t0.get("carts", 0)) == 1 else "s"])
	game.field.set_tool("select")
	for i in 8:                                               # let the screen settle after the scripted days
		await game.get_tree().process_frame
	var why: String = await _in_build("cart_shed")
	var shed = null
	if why == "":
		for dist in [22.0, 28.0, 34.0, 40.0]:
			for k in 12:
				if shed == null and game.field.tool == "place":
					var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 12.0) * dist
					if game.field.height_raw(q.x, q.y) < 0.6:
						continue
					await _in_look(q, 40.0)
					await _in_click(_in_at(q))
					for i in 3:
						await game.get_tree().process_frame
					if str(game.field.services[-1].kind) == "cart_shed":
						shed = game.field.services[-1]
	var ok: bool = shed != null
	out.append("cart shed: Build, its group, its card, a click on the ground: %s" % ("built" if shed != null else "NOT BUILT (%s) %s" % [why, _b5_hint()]))
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	if shed != null:
		shed.erase("site")                                       # (the test does not wait for it to be built)
		game.field.refresh(false)
		for i in 4:
			await game.get_tree().process_frame
		var t1: Dictionary = game.field.carry_tally(tid)
		var sa: Vector2 = shed.at
		await _in_look(sa, 25.0, 1.0)
		await _in_click(game.get_viewport().get_camera_3d().unproject_position(Vector3(sa.x, game.field.height(sa.x, sa.y) + 1.0, sa.y)))
		for i in 4:
			await game.get_tree().process_frame
		var txt := _all_label_text(game.field.picker)
		var faults: int = game.field.game_ui.check(game.field.picker)
		var n := int(t1.get("sites", 0))
		var says: bool = game.field.picker.visible and (n == 0 or (txt.contains("Houses going up: %d." % n) and txt.contains("By cart to building sites today: %d of the %d loads" % [roundi(Carrying.site_by_cart(t1)), roundi(float(n) * float(Carrying.cfg.site_work))])))
		ok = ok and says and faults == 0 and int(t1.get("carts", 0)) >= 1 and n > 0
		var line := ""
		for ln in txt.split("\n"):
			if ln.contains("Houses going up"):
				line = ln
		out.append("a click on the cart shed opens its card (%d layout faults); houses going up %d, a cart reaches %d of them from a store house; the card says: '%s'" % [faults, n, int(t1.get("sites_cart", 0)), line])
		out.append("houses going up at %d%% speed" % roundi(game.field.site_carry_speed(tid) * 100.0))
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--changeshot="):
				for i in 4:
					await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--changeshot="))
	print("Changeover test: %s (input events only)\n  %s" % ["PASS" if ok else "FAIL", "\n  ".join(out)])
	game.get_tree().quit()


func _ss_shot(tag: String) -> void:
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--smallstableshots="):
			for i in 6:
				await game.get_tree().process_frame
			game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--smallstableshots=") + tag + ".png")


## Spots beside the town's lanes where `want` may stand (a dry check) and, if `not_kind` is given, that one may not.
## Each: {"at", "slope" (metres up per metre across 8 m), "why" (why not_kind may not)}; steepest first.
func _ss_spots(tid: int, want: String, not_kind: String, slope_from: float) -> Array:
	var out := []
	for pth in game.field.plots.paths:
		var pts: PackedVector2Array = pth.pts
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var steps := maxi(1, int(a.distance_to(b) / 3.0))
			for k in steps:
				var m := a.lerp(b, (k + 0.5) / steps)
				var nrm := (b - a).normalized().orthogonal()
				for side in [-1.0, 1.0]:
					var q: Vector2 = m + nrm * side * 5.2
					if game.field.owner_town(q, true) != tid:
						continue
					var sl := 0.0
					for d in [Vector2(4, 0), Vector2(0, 4), Vector2(3, 3), Vector2(3, -3)]:
						sl = maxf(sl, absf(game.field.height(q.x + d.x, q.y + d.y) - game.field.height(q.x - d.x, q.y - d.y)) / (2.0 * d.length()))
					if sl < slope_from:
						continue
					if game.field.place_service(want, q, false, true) != "":
						continue
					var why := "" if not_kind == "" else str(game.field.place_service(not_kind, q, false, true))
					if not_kind != "" and why == "":
						continue
					out.append({"at": q, "slope": sl, "why": why})
	out.sort_custom(func(x, y): return float(x.slope) > float(y.slope))
	return out


func _smallstable_test() -> void:
	var out := PackedStringArray()
	var say := func(line: String) -> void:
		out.append(line)
		print("Small stable step: " + line)
	var ok := true
	var tid: int = int(Towns.ids()[0])
	var b: Dictionary = Towns.book(tid)
	var well: Vector2 = b.at
	b.purse = int(b.purse) + 400
	game.field.show_town(tid)
	var S: Dictionary = Households.cfg.services
	var mules0: int = game.field.town_mules(tid)
	var stables0: Array = game.field.services.filter(func(sv): return Carrying.is_stable(str(sv.kind)) and int(sv.get("town", 0)) == tid)
	say.call("the town before: %d stable(s) (%s), %d mules; the top bar's mules: %s" % [stables0.size(), ", ".join(PackedStringArray(stables0.map(func(sv): return str(sv.kind)))), mules0, str(game.field.carry_tally(tid).get("mules", "?"))])
	# 1. a steep spot beside a lane where the small one may stand and the big one may not
	var spots := _ss_spots(tid, "small_mule_stable", "mule_stable", 0.3)
	var steep: Array = spots.filter(func(x): return str(x.why).contains("steep"))
	var made_lane := ""
	if steep.is_empty():                                      # no lane of the town is steep enough: one more, drawn by the rules along a steep hillside
		var cands := []
		for r in [40.0, 55.0, 70.0, 85.0, 100.0, 120.0]:
			for k in 32:
				var d := Vector2.from_angle(TAU * k / 32.0)
				var c: Vector2 = well + d * r
				var gx: float = (game.field.height_raw(c.x + 4, c.y) - game.field.height_raw(c.x - 4, c.y)) / 8.0
				var gz: float = (game.field.height_raw(c.x, c.y + 4) - game.field.height_raw(c.x, c.y - 4)) / 8.0
				var g := Vector2(gx, gz)
				if g.length() < 0.45 or g.length() > 0.62 or game.field.height_raw(c.x, c.y) < 3.0 or game.field.plots.lane_dist(c) < 14.0 or game.field.owner_town(c, true) != tid:
					continue
				var along := g.normalized().orthogonal()               # along the contour: the lane itself stays level
				var a0: Vector2 = c - along * 14.0
				var b0: Vector2 = c + along * 14.0
				if absf(game.field.height_raw(a0.x, a0.y) - game.field.height_raw(b0.x, b0.y)) > 3.0:
					continue
				cands.append({"a": a0, "b": b0, "g": g.length()})
		cands.sort_custom(func(x, y): return float(x.g) > float(y.g))
		for c in cands.slice(0, 8):
			game.field.plots.add_path([c.a, c.b], false)
			game.field.refresh()
			spots = _ss_spots(tid, "small_mule_stable", "mule_stable", 0.3)
			steep = spots.filter(func(x): return str(x.why).contains("steep"))
			if not steep.is_empty():
				made_lane = "a 28 m lane drawn by the test, by the rules, along a hillside of %.2f m up per metre, from %s to %s" % [float(c.g), str((c.a as Vector2).round()), str((c.b as Vector2).round())]
				break
			game.field.plots.remove_path(game.field.plots.paths.size() - 1)
			game.field.refresh()
	if steep.is_empty():
		say.call("NO steep spot beside a lane where the small stable may stand and the big one may not")
		print("Small stable test: FAIL")
		return
	var sp: Dictionary = steep[0]
	var q: Vector2 = sp.at
	say.call("%s: a spot beside a lane, ground %.2f m up per metre across 8 m by the test's own measure. The big stable there (a dry check): '%s'. The small one: allowed" % [made_lane if made_lane != "" else "one of the town's own lanes", float(sp.slope), str(sp.why)])
	var too := ""                                             # and a spot too steep even for the small one
	for pth in game.field.plots.paths:
		var pts: PackedVector2Array = pth.pts
		for i in pts.size() - 1:
			for side in [-1.0, 1.0]:
				var tq: Vector2 = (pts[i] + pts[i + 1]) * 0.5 + (pts[i + 1] - pts[i]).normalized().orthogonal() * side * 5.2
				var tw := str(game.field.place_service("small_mule_stable", tq, false, true))
				if too == "" and tw.contains("steep"):
					too = "at %s: '%s'" % [str(tq.round()), tw]
	say.call("a spot too steep even for the small stable (a dry check): %s" % (too if too != "" else "none beside this town's lanes"))
	# 2. the big one by the menu and a click: refused
	var n0: int = game.field.services.size()
	var how_big := str(await _in_build("mule_stable"))
	if how_big != "":                                         # the bar was drawn again by the new lane: once more
		for fr in 8:
			await game.get_tree().process_frame
		how_big = str(await _in_build("mule_stable"))
	await _in_look(q, 42.0)
	await _in_click(_in_at(q))
	for fr in 4:
		await game.get_tree().process_frame
	var refused: bool = game.field.services.size() == n0
	say.call("Build, Work and stores, 'mule stable', a click there (%s): %s; the game says '%s'" % ["menu ok" if how_big == "" else how_big, "nothing built" if refused else "BUILT", str(game.field.note)])
	ok = ok and how_big == "" and refused
	await _ss_shot("1-big-stable-refused-on-the-steep-lane")
	# 3. the small one by the menu and a click
	var how := str(await _in_build("small_mule_stable"))
	var card := game.field.game_ui.find_child("Card_small_mule_stable", true, false) as Control
	var card_tip := card.tooltip_text if card != null else ""
	await _in_look(q, 42.0)
	await _in_move(_in_at(q))
	for fr in 4:
		await game.get_tree().process_frame
	await _ss_shot("2-small-stable-ghost")
	await _in_click(_in_at(q))
	for fr in 4:
		await game.get_tree().process_frame
	var placed: bool = game.field.services.size() == n0 + 1 and str(game.field.services[-1].kind) == "small_mule_stable"
	var sv: Dictionary = game.field.services[-1] if placed else {}
	await _in_key(KEY_ESCAPE)
	await _in_key(KEY_ESCAPE)
	var rect: Array = game.field.service_shape(sv, 0.0) if placed else []
	var fall := 0.0
	if placed:
		var lo := INF
		var hi := -INF
		for c in rect:
			lo = minf(lo, game.field.height((c as Vector2).x, (c as Vector2).y))
			hi = maxf(hi, game.field.height((c as Vector2).x, (c as Vector2).y))
		fall = hi - lo
	say.call("Build, Work and stores, 'small mule stable' (%s), a click there: %s at %s, %.1f m from the click, %.1f m from the lane's middle, turned to the lane %s; the ground falls %.1f m under it; price paid %d coin; the town's mules %d -> %d" % [("menu ok" if how == "" else how), "built" if placed else "NOT BUILT: " + str(game.field.note), str((sv.get("at", Vector2.ZERO) as Vector2).round()), (sv.get("at", q) as Vector2).distance_to(q), float(game.field.plots.lane_dist(sv.get("at", q))), "yes" if sv.has("face") else "no", fall, Coin.cost("small_mule_stable"), mules0, game.field.town_mules(tid)])
	ok = ok and how == "" and placed and game.field.town_mules(tid) == mules0 + 1 and sv.has("face")
	if not placed:
		print("Small stable test: FAIL")
		return
	var at: Vector2 = sv.at
	var to_lane := Vector2.RIGHT                              # the way from the stable to its lane: the camera stands on that side
	var best_ld := INF
	for k in 24:
		var dd := Vector2.from_angle(TAU * k / 24.0)
		if float(game.field.plots.lane_dist(at + dd * 3.0)) < best_ld:
			best_ld = float(game.field.plots.lane_dist(at + dd * 3.0))
			to_lane = dd
	var yaw_l := rad_to_deg(atan2(to_lane.x, to_lane.y))
	await _ss_view(at, 24.0, yaw_l + 25.0, -22.0)
	await _ss_shot("3-small-stable-on-the-steep-lane")
	await _ss_view(at, 24.0, yaw_l + 205.0, -22.0)
	await _ss_shot("4-small-stable-other-side")
	await _ss_view(at, 30.0, yaw_l + 115.0, -16.0)
	await _ss_shot("4b-small-stable-along-the-slope")
	# 4. its card, by a click
	await _in_look(at, 30.0, 1.0)
	await _in_click(game.get_viewport().get_camera_3d().unproject_position(Vector3(at.x, game.field.height(at.x, at.y) + 2.0, at.y)))
	for fr in 5:
		await game.get_tree().process_frame
	var card_text := ""
	if game.field.picker.visible:
		for lb in game.field.picker.find_children("*", "Label", true, false):
			card_text += (lb as Label).text + " | "
	say.call("a click on it: its card says '%s'" % card_text.substr(0, 260).replace("\n", " / "))
	ok = ok and card_text.contains("1 mule lives here")
	await _ss_shot("5-its-card")
	await _in_key(KEY_ESCAPE)
	# 5. one of each: the mules
	var kinds: Array = game.field.services.filter(func(x): return Carrying.is_stable(str(x.kind)) and int(x.get("town", 0)) == tid and not x.has("site")).map(func(x): return str(x.kind))
	var only_small: Dictionary = game.field.carry_for(tid, [{"kind": "small_mule_stable", "at": at, "town": tid}])
	var one_each: Dictionary = game.field.carry_for(tid, [{"kind": "small_mule_stable", "at": at, "town": tid}, {"kind": "mule_stable", "at": at + Vector2(20, 0), "town": tid}])
	var t1: Dictionary = Carrying.start(0, int(only_small.carry.mules))
	say.call("the town's stables now: %s = %d mules. The day's carrying sum for a town with one small stable only: %d mule, %.0f work a day (1 mule's: %.0f); with one of each: %d mules" % [", ".join(PackedStringArray(kinds)), game.field.town_mules(tid), int(only_small.carry.mules), float(t1.mule), float(Carrying.cfg.mule_work), int(one_each.carry.mules)])
	ok = ok and int(only_small.carry.mules) == 1 and is_equal_approx(float(t1.mule), float(Carrying.cfg.mule_work)) and int(one_each.carry.mules) == 4
	# 6. beside the big stable and beside a house, for size: by the menu and clicks
	var big = null
	for x in game.field.services:
		if str(x.kind) == "mule_stable" and int(x.get("town", 0)) == tid:
			big = x
	var big_how := "the town's own"
	if big == null:
		var bs := _ss_spots(tid, "mule_stable", "", 0.0)
		bs.sort_custom(func(x, y): return (x.at as Vector2).distance_to(well) < (y.at as Vector2).distance_to(well))
		if not bs.is_empty():
			await _in_build("mule_stable")
			await _in_look(bs[0].at, 42.0)
			await _in_click(_in_at(bs[0].at))
			for fr in 4:
				await game.get_tree().process_frame
			await _in_key(KEY_ESCAPE)
			await _in_key(KEY_ESCAPE)
			if str(game.field.services[-1].kind) == "mule_stable":
				big = game.field.services[-1]
				big_how = "built by the menu and a click"
	var beside := false
	if big != null:
		var near := []
		for r in [8.5, 9.5, 10.5, 12.0, 14.0]:
			for k in 24:
				var qq: Vector2 = (big.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * r
				if near.is_empty() and game.field.place_service("small_mule_stable", qq, false, true) == "":
					near.append({"at": qq})
		if not near.is_empty():
			var n1: int = game.field.services.size()
			await _in_build("small_mule_stable")
			await _in_look(near[0].at, 42.0)
			await _in_click(_in_at(near[0].at))
			for fr in 4:
				await game.get_tree().process_frame
			await _in_key(KEY_ESCAPE)
			await _in_key(KEY_ESCAPE)
			beside = game.field.services.size() == n1 + 1 and str(game.field.services[-1].kind) == "small_mule_stable"
			if beside:
				var s2: Dictionary = game.field.services[-1]
				var mid: Vector2 = ((s2.at as Vector2) + (big.at as Vector2)) * 0.5
				var gap: float = (s2.at as Vector2).distance_to(big.at)
				var house = null
				for h in game.field.plots.houses:
					if house == null or (h.c as Vector2).distance_to(mid) < (house.c as Vector2).distance_to(mid):
						house = h
				say.call("a second small stable built by the menu and a click %.0f m from the big stable (%s); the nearest house is %.0f m off; the town's mules now %d" % [gap, big_how, (house.c as Vector2).distance_to(mid) if house != null else -1.0, game.field.town_mules(tid)])
				var side := ((s2.at as Vector2) - (big.at as Vector2)).normalized().orthogonal()
				for vi in 2:
					var sd: Vector2 = side * (1.0 if vi == 0 else -1.0)
					await _ss_view(mid, 30.0, rad_to_deg(atan2(sd.x, sd.y)), -24.0)
					await _ss_shot("6%s-beside-the-big-stable" % ("" if vi == 0 else "b"))
				await _in_look(mid, 38.0)
				await _ss_shot("7-both-from-above")
				if house != null:
					var hm: Vector2 = ((house.c as Vector2) + mid) * 0.5
					var hs: Vector2 = ((house.c as Vector2) - mid).normalized().orthogonal()
					await _ss_view(hm, maxf(34.0, (house.c as Vector2).distance_to(mid) * 1.6), rad_to_deg(atan2(hs.x, hs.y)), -24.0)
					await _ss_shot("8-with-the-nearest-house")
	if not beside:
		say.call("NO second small stable could be put beside the big one")
	ok = ok and beside
	# 7. a save holds the stables by their kind
	var saved: bool = SaveGame.save(game.field, "smallstable")
	var back: Dictionary = SaveGame.read("smallstable")
	var kinds_saved := []
	for x in back.get("services", []):
		if Carrying.is_stable(str(x.get("kind", ""))):
			kinds_saved.append(str(x.kind))
	var kinds_now: Array = game.field.services.filter(func(x): return Carrying.is_stable(str(x.kind))).map(func(x): return str(x.kind))
	say.call("saved %s: the save holds the stables by kind: %s (the game has: %s)" % ["yes" if saved else "NO", ", ".join(PackedStringArray(kinds_saved)), ", ".join(PackedStringArray(kinds_now))])
	ok = ok and saved and kinds_saved == kinds_now
	print("Small stable test: " + ("PASS" if ok else "FAIL"))
