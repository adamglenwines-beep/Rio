extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Plots, checks and cliffs run, G4 and G5: a breakwater from the shore and one from a quay, drawn, walked along, saved, loaded and taken away
## with the real mouse and keys. Can people, mules and carts get to its end, and do they follow the slope that is drawn? It starts a new
## game, so it needs no save; it needs a window, as real clicks do:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 1600x900 -- --play --qa=res://tests/qa/breakwater.gd
## Prints what failed, then "Breakwaters: N checks, M failed" (about a minute).
## Pictures as well, with people, a mule and a cart out on them: --out=<dir> --view=name,x,z,yaw,pitch,dist[,height]  --hour=11.5  --frames=5

const LANE := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)]
const DOWN := [Vector2(92, 12), Vector2(94, 23), Vector2(97.6, 32)]                  # a lane down to the quay, without steps
const QUAY := [Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)]
const SHORE := [Vector2(102.6, -40), Vector2(111, -41), Vector2(113, -27)]           # from the shore below the lane
const FROM_QUAY := [Vector2(107.2, 24.3), Vector2(113, 28), Vector2(112, 39)]        # the first click lies a little off the quay's edge
const SLOT := "drawn-breakwaters"

static var loading := {}               # what the script wants to know once the game is loaded (loading starts it again)

var m
var f
var checks := 0
var bad := 0


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	var was := loading
	loading = {}
	if was.is_empty():
		await _town()
		await _draw()
		_walk()
		if QA.arg("out") != "":
			await _pictures()
			return
		loading = {"checks": checks, "bad": bad, "stands": _stands()}
		f.save_game(SLOT)
		f.load_game(SLOT)
		return
	checks = int(was.checks)
	bad = int(was.bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
	check(_stands() == was.stands, "the breakwaters are not the same after a save and a load")
	_walk()
	await _cards()
	await _take_away()
	print("Breakwaters: %d checks, %d failed" % [checks, bad])
	m.get_tree().quit(0 if bad == 0 else 1)


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		bad += 1
		print("FAILED: %s (the game says: %s)" % [what, str(f.note).replace("\n", " / ")])


func _frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func _town() -> void:
	f.set_tool("select")
	f.new_game()
	f.place_service("fountain", Vector2(66, -66))
	Towns.book(0).purse = 5000
	for k in ["stone", "wood", "lime"]:
		Towns.book(0).stock[k] = 500
	f.plots.add_path(LANE, false)
	f.refresh()
	f.finish_steps()
	f.show_town(0)
	var E := Quay.line(QUAY, [true, true, true])
	check(f.quays().build(f.quays().look(E.pts, E.turns)) == "", "a quay to start from")
	f.plots.add_path(DOWN, false)
	f.refresh()
	f.finish_steps()
	await _frames(4)
	f.game_ui.update()
	await _frames(2)


func _look(q: Vector2, dist := 60.0) -> void:
	await m.play("play_test")._in_look(q, dist, maxf(0.0, -PlotField.height(q.x, q.y)))


## Where a spot is on the screen (on the water, not on the ground under it).
func _at(q: Vector2) -> Vector2:
	return m.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, maxf(PlotField.height(q.x, q.y), 0.0), q.y))


func _click(q: Vector2) -> void:
	await m.play("play_test")._in_click(_at(q))


func _walls() -> Array:
	return f.breakwalls().all()


func _stands() -> String:
	return str(_walls().map(func(e): return [str(e[0].pts), str(e[1].get("kind")), str(e[1].get("line")), str(e[1].get("ys"))]))


func _draw() -> void:
	await _look(Vector2(106, -34))
	check(await m.play("play_test")._in_build("breakwall") == "", "Build, then the card of a breakwall")
	await _click(Vector2(116, -34))
	check(f.wall_pts.is_empty(), "it cannot begin out in the water")
	await _click(SHORE[0])
	await _held(SHORE[0], "the shore")
	await m.play("play_test")._in_move(_at(SHORE[1]))
	OS.delay_msec(150)
	await m.play("play_test")._in_move(_at(SHORE[1]) + Vector2(1, 0))
	check(str(f.breakwalls()._looked[1].get("kind")) == "lane", "while it is drawn the slope up to the lane shows")
	await _click(SHORE[1])
	await _click(SHORE[2])
	await m.play("play_test")._in_key(KEY_ENTER)
	await _frames(6)
	var stone := int(Breakwall.cost(Breakwall.length(SHORE)).stone)
	check(_walls().size() == 1 and absi(500 - int(Towns.book(0).stock.stone) - stone) <= 60 + stone, "Enter builds it")
	check(_says(BreakwallWay.cfg().words.walk), "the game says that people, mules and carts can go out on it")
	await _look(Vector2(108, 30))
	await _build_again()
	await _click(Vector2(103, 20))
	check(f.wall_pts.size() == 1 and f.quays().run_at(f.wall_pts[0]).size() == 2, "a click on a quay's paving starts at its edge")
	await m.play("play_test")._in_key(KEY_ESCAPE)
	await _click(FROM_QUAY[0])
	check(f.wall_pts.size() == 1 and f.quays().run_at(f.wall_pts[0]).size() == 2, "a click close by a quay starts at its very edge")
	await _held(FROM_QUAY[0], "a quay")
	await _click(Vector2(104, 8))
	check(f.wall_pts.size() == 1 or f.wall_why != "", "a breakwater does not run over a quay")
	while f.wall_pts.size() > 1:
		await m.play("play_test")._in_key(KEY_BACKSPACE)
	await _click(FROM_QUAY[1])
	await _click(FROM_QUAY[2])
	await m.play("play_test")._in_key(KEY_ENTER)
	await _frames(6)
	check(_walls().size() == 2 and str(_walls()[1][1].get("kind")) == "quay", "a second one from the quay")
	check(_says(BreakwallWay.cfg().words.walk), "and a cart can get to it over the quay")
	var near: Vector2 = f.wall_start(Vector2(103.4, 4.8))
	check(f.wall_check([near, Vector2(112, 1)]) == "", "one may start close by the quay's own beginning too")
	check(f.wall_check([near, Vector2(108, 13.5), Vector2(111, 20)]) != "", "but not run close along its edge")
	var q: Dictionary = f.quays().standing()[0]
	check(f.quays().holds(q) != "", "the quay stays while the wall from it would begin out in the water without it")
	var out: Dictionary = _walls()[1][0]
	var was: Vector2 = out.at
	out.at = near
	check(PlotField.wall_ashore(near, PlotField.height_raw) and f.quays().holds(q) == "", "it may go when that wall would begin on the shore")
	out.at = was
	await m.play("play_test")._in_key(KEY_ESCAPE)
	check(str(_under(Vector2(104, 12)).get("kind")) == "quay" and str(_under(Vector2(105, 24.5)).get("kind")) == "quay", "a click on the quay's paving is on the quay, though the breakwater's box reaches over it")
	check(str(_under(Vector2(113, 33)).get("kind")) == "breakwall", "and one on the breakwater on that")
	check(_under(Vector2(108.8, 33)).is_empty(), "one on the water between them on neither")
	await m.play("play_test")._in_key(KEY_ESCAPE)


## A10: the pointer held still on the first click, then a hand's breadth from it, then 1.2 m: every frame draws, and no error is printed (the
## run stops at one).
func _held(q: Vector2, where: String) -> void:
	for off: Vector2 in [Vector2.ZERO, Vector2(0.1, 0), Vector2(1.2, 0), Vector2(1.3, 0), Vector2(0, 1.2), Vector2(0, -1.25)]:
		OS.delay_msec(130)                                         # (the slope is looked at again every 120 ms)
		await m.play("play_test")._in_move(_at(q + off))
		await _frames(3)
		f._draw_preview()
		var w: Dictionary = f.breakwalls()._looked[1]
		check(w.is_empty() or ((w.pts as Array).size() > 1), "a wall begun on %s, the pointer %.1f m off" % [where, off.length()])


## Is that on the screen, in the message that comes up or in a card?
func _says(t: String) -> bool:
	return m.get_tree().root.find_children("*", "Label", true, false).any(func(l): return l.is_visible_in_tree() and str(l.text).contains(t))


## The building or harbour thing a click there would open, or {}.
func _under(q: Vector2) -> Dictionary:
	var r = f.service_under(_at(q))
	return {} if r == null else r


func _build_again() -> void:
	if str(f.place_kind) != "breakwall" or f.tool != "place":
		check(await m.play("play_test")._in_build("breakwall") == "", "Build, then the card of a breakwall, again")


## From the well to the outer end of each: a person's way and a cart's, and the heights they go at.
func _walk() -> void:
	for e in _walls():
		if e[1].is_empty():
			check(false, "no way on to the wall at %s" % str(e[0].at))
			continue
		var end: Vector2 = e[1].pts[-1]
		for who: Array in [["person", -1.0], ["cart", float(Carrying.cfg.cart_grade)]]:
			var t := _trip(who[0], end, who[1])
			check(not t.is_empty() and (t.path[-1] as Vector2).distance_to(end) < 0.1, "a %s gets to the outer end of the one at %s" % [who[0], str((e[0].at as Vector2).round())])
			if t.is_empty():
				continue
			var worst := 0.0
			var where := ""
			var jump := 0.0
			var steep := 0.0
			var was := NAN
			var heights := []
			for k in 4000:                                         # every 10 cm of the way out
				var w := Movers.where(t, k * 0.1)
				if not bool(w.seen) or bool(w.back) or bool(w.still):
					break
				heights.append(float(w.y))
				var on_it: bool = is_finite(f.breakwalls().y_at(w.at))
				if on_it:
					if absf(f.walk_y(w.at) - float(w.y)) > worst:
						worst = absf(f.walk_y(w.at) - float(w.y))
						where = "%s: %.2f, ground or lane there %.2f, the wall %.2f, they go at %.2f" % [str((w.at as Vector2).snapped(Vector2(0.1, 0.1))), f.walk_y(w.at), f.stand_height(w.at), f.breakwalls().y_at(w.at), w.y]
					if not is_nan(was):
						jump = maxf(jump, absf(float(w.y) - was))
					was = w.y
				else:
					was = NAN
				if on_it:
					if heights.size() > 40:
						steep = maxf(steep, absf(heights[-1] - heights[-41]) / 4.0)
			check(worst < 0.1, "the %s goes on the paving that is drawn (%.2f m off at most; at %s)" % [who[0], worst, where])
			check(jump < 0.06, "and up or down it evenly (%.2f m in 10 cm at most)" % jump)
			check(steep < 0.2, "never steeper than a cart road (%.2f)" % steep)
			print("  %s to %s: %.0f m, at the end %.2f m over the sea; steepest near the wall %.2f" % [who[0], str(end.round()), float(t.len), heights[-1], steep])


func _trip(kind: String, to: Vector2, grade: float) -> Dictionary:
	var p := Movers.route(f.walk_map(), Vector2(72, -58), to, grade)
	if p.size() < 2:
		return {}
	var t := Movers._trip("cart" if kind == "cart" else ("mule" if kind == "mule" else "people"), Movers._fine(p), 0.0, 20.0)
	t.start = 0.0
	t.speed = 1.0
	t.merge(f.walk_heights(t.path, t.cum), true)
	return t


## The card of each says who can go out on it.
func _cards() -> void:
	for e in _walls():
		var mid := ((e[0].pts[1] as Vector2) + (e[0].pts[2] as Vector2)) * 0.5
		await _look(mid)
		await m.play("play_test")._in_click(_at(mid))
		await _frames(4)
		check(_says(BreakwallWay.cfg().words.walk), "its card says who can go out on it: %s" % str(m.get_tree().root.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree() and str(l.text).length() > 30).map(func(l): return str(l.text).left(160))))
		await m.play("play_test")._in_key(KEY_ESCAPE)


## The first is taken away by its card: the way on goes with it.
func _take_away() -> void:
	var gone: Dictionary = _walls()[0][0]
	var foot: Vector2 = _walls()[0][1].line[0].lerp(_walls()[0][1].line[1], 0.6)
	check(f.walk_y(foot) > f.stand_height(foot) + 0.3, "on the slope one stands over the beach")
	var mid := ((gone.pts[1] as Vector2) + (gone.pts[2] as Vector2)) * 0.5
	await _look(mid)
	await _click(mid)
	await _frames(4)
	for b in m.get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and str(b.text).strip_edges().begins_with("Delete ("):
			await m.play("play_test")._in_click(b.get_global_rect().get_center())
			break
	await _frames(4)
	if f.game_ui.get_node_or_null("AskBox") != null:           # N32: the question before it goes
		await m.play("play_test")._in_press("Answer0", f.game_ui.get_node("AskBox"))
	await _frames(6)
	check(_walls().size() == 1, "Delete, on its card")
	check(is_equal_approx(f.walk_y(foot), f.stand_height(foot)), "and the slope is gone with it")


## People, a mule and a cart along each of them, standing still for the picture.
func _pictures() -> void:
	f.movers.on = true
	var now := float(Coin.cfg.rent.every_seconds) * 0.4
	for i in 900:
		await m.get_tree().process_frame
		if not f.movers._building:
			break
	var all := []
	for e in _walls():
		var end: Vector2 = e[1].pts[-1]
		var back := 2.0
		for kind: String in ["people", "people", "cart", "mule"]:
			var t := _trip(kind, end, float(Carrying.cfg.cart_grade) if kind == "cart" else -1.0)
			if t.is_empty():
				continue
			var like: Array = f.movers.trips.filter(func(x): return x.kind == kind)
			var T: Dictionary = (like[all.size() % like.size()] as Dictionary).duplicate() if not like.is_empty() else {"look": Color(0.3, 0.6, 0.2, 0), "who": "man", "tall": 1.0, "aside": 0.4, "step": 0.3, "room": []}
			T.merge(t, true)
			T.speed = 1.0
			T.start = now - (float(t.len) - back)
			T.end = now + 900.0
			var room := PackedFloat32Array()
			room.resize(T.path.size())
			room.fill(0.5)
			T.room = [room, room]
			all.append(T)
			back += 6.0
	QA.prep(m, float(QA.arg("hour", "11.5")))
	Engine.time_scale = 0.0
	m.get_viewport().disable_3d = false
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--view="):
			continue
		var b := a.trim_prefix("--view=").split(",")
		QA.look(m, Vector3(float(b[1]), float(b[6]) if b.size() > 6 else 1.0, float(b[2])), float(b[3]), float(b[4]), float(b[5]))
		var n := int(QA.arg("frames", "5"))
		for i in n:
			f.movers.trips = all
			Coin.clock = now
			await QA.snap(m, "%s/%s.jpg" % [QA.arg("out"), b[0]] if i == n - 1 else "", 1)
		print("Picture: " + b[0])
	m.get_tree().quit()
