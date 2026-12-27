extends "res://tests/qa/terrace_tool.gd"
## Part N (27 Dec 2026), Adam's feedback on v1.455: cart roads on terraces (N20), one stone where a lane's wall meets a terrace's (N19), a terrace built stone by
## stone and begun before its stone is there (N17). All with real clicks.
##   --play --plotdraw --askplots --qa=res://tests/qa/terrace_build.gd --do=road,stones,laid,short,film --out=DIR [--nopics]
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
		await P._in_click((f.game_ui.tool_buttons["cart"] as Control).get_global_rect().get_center())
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


# ---- N19: a terrace, then a road past its end, another right across it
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
	print("Tool: %d stretches of wall, %d left out, %d made shorter" % [all, out_, short_])
	_bare(true)
	for v in views:
		await _cam(views[v][0], rad_to_deg(atan2(-up.x, -up.y)) + float(views[v][1]), -34, 17)
		await _shot("stones_%s_2after" % v)
	for bt in W._batches:                                      # (as it was before N19)
		bt.erase("cus")
	W._hidden_for = 0
	W.rehide()
	for v in views:
		await _cam(views[v][0], rad_to_deg(atan2(-up.x, -up.y)) + float(views[v][1]), -34, 17)
		await _shot("stones_%s_1before" % v)
	_bare(false)


## (until terraces are laid stone by stone, a wall stands at once)
func _finish_walls() -> void:
	f.terrace_view.all_now()
	await _frames(2)
