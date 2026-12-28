extends RefCounted
const QA := preload("res://tests/qa/qa.gd")
## Plots, checks and cliffs run, D3 and G6: a curved quay with a pier and a dockhouse, and a quay out over the water, drawn, saved,
## loaded and taken away with the real mouse and keys. It starts a new game, so it needs no save; it needs a window, as real clicks do:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 1600x900 -- --play --qa=res://tests/qa/quays.gd
## Prints what failed, then "Drawn quays: N checks, M failed" (about a minute).
## Pictures instead, of quays built by the rules in a saved game (--qasave=<slot>):
##   --quays=x,z,c;x,z,s;x,z|...  (c = the edge from there on is a curve, s = it is straight)  --piers=x,z,x,z|...  --houses=x,z|...
##   (dockhouses)  --ramps=x,z|...  --view=name,x,z,yaw,pitch,dist  --out=<dir>  --hour=11.5  --frames=5

const LANE := [Vector2(72, -58), Vector2(86, -58), Vector2(93, -46), Vector2(95, -28), Vector2(92, -8), Vector2(92, 12)]
const CURVE := [Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)]
const OUT := [Vector2(103, -38), Vector2(110.5, -37), Vector2(110.5, -23), Vector2(104, -22)]   # out from the shore, along, and back
const SLOT := "drawn-quays"

static var loading := {}               # what the script wants to know once the game is loaded (loading starts it again)

var m
var f
var checks := 0
var bad := 0


func run(main) -> void:
	m = main
	f = m.field
	if QA.arg("quays") != "":
		await _pictures()
		return
	m.get_viewport().disable_3d = true                          # (the clicks work without the picture, which takes seconds a frame here)
	var was := loading
	loading = {}
	if was.is_empty():
		await _town()
		await _draw_curve()
		await _build_on_it()
		loading = {"checks": checks, "bad": bad, "stands": _stands()}
		f.save_game(SLOT)
		f.load_game(SLOT)
		return
	checks = int(was.checks)
	bad = int(was.bad)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))
	check(_stands() == was.stands, "the harbour is not the same after a save and a load")
	await _take_away()
	await _draw_out()
	await _set_back()
	await _no_way_on()
	print("Drawn quays: %d checks, %d failed" % [checks, bad])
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
	await _frames(4)
	f.game_ui.update()
	await _frames(2)


## Straight down on a place, so near that every click below is clear of the panels.
func _look(q: Vector2, dist := 60.0) -> void:
	await m.play("play_test")._in_look(q, dist, maxf(0.0, -PlotField.height(q.x, q.y)))


## Where a spot is on the screen (on the water, not on the ground under it).
func _at(q: Vector2) -> Vector2:
	return m.get_viewport().get_camera_3d().unproject_position(Vector3(q.x, maxf(PlotField.height(q.x, q.y), 0.0), q.y))


func _click(q: Vector2) -> void:
	await m.play("play_test")._in_click(_at(q))


func _quays() -> Array:
	return f.quays().standing()


func _count(kind: String) -> int:
	return f.services.filter(func(s): return str(s.kind) == kind).size()


## All that stands in the harbour and the ways over it, to be compared.
func _stands() -> String:
	var out := []
	for s in f.services:
		if str(s.kind) in ["quay", "pier", "dockhouse"]:
			out.append([str(s.kind), str(s.at), str(s.get("dir")), str(s.get("pts")), str(s.get("turns")), str(s.get("poly")), "%.2f" % float(s.get("area", 0.0))])
		if str(s.kind) == "quay":
			out.append(f.quays().ways(s).map(func(w): return [str(w.kind), str(w.pts)]))
	return str(out)


func _build(kind: String) -> void:
	var why: String = await m.play("play_test")._in_build(kind)
	check(why == "", "Build, then the card of a %s: %s" % [kind, why])


func _draw_curve() -> void:
	var Q = f.quays()
	await _look(Vector2(103, 18))
	await _build("quay")
	check(Q.curved == true, "the first stretch of a session is a curve")
	for q in CURVE.slice(0, 3):
		await _click(q)
	check(Q.pts.size() == 3 and str(Q.plan.get("why", "?")) == "", "three clicks along the water")
	check(Q.plan.get("pts", []).size() > 6 and (Q.plan.get("turns", [0]) as Array).is_empty(), "they make one smooth curve")
	await m.play("play_test")._in_key(KEY_V)
	check(Q.curved == false, "the key V makes the next stretch straight")
	check(await m.play("play_test")._in_press("Quay_curved") and Q.curved == true, "the button Curved is on the screen and answers")
	check(await m.play("play_test")._in_press("Quay_straight") and Q.curved == false, "so is the button Straight")
	await _click(CURVE[3])
	check(Q.pts.size() == 4 and Q.bent == [true, true, false], "a straight stretch after two curved ones")
	await m.play("play_test")._in_key(KEY_BACKSPACE)
	check(Q.pts.size() == 3 and Q.bent == [true, true], "Backspace takes it back")
	await m.play("play_test")._in_key(KEY_V)
	await _click(CURVE[3])
	var want: Dictionary = Q.plan
	var coin := int(Towns.book(0).purse)
	await m.play("play_test")._in_key(KEY_ENTER)
	await _frames(6)
	check(_quays().size() == 1, "Enter builds it")
	if _quays().is_empty():
		return
	var s: Dictionary = _quays()[0]
	check(s.pts == want.pts and is_equal_approx(float(s.area), float(want.area)), "it is what the preview showed")
	check(coin - int(Towns.book(0).purse) == int(Quay.cost(float(s.area)).coin), "it costs what its area costs")
	for q in CURVE.slice(1, 3):
		check(Quay.on_edge(q, s.pts, 0.35), "its edge runs through the click at %s" % str(q))


func _build_on_it() -> void:
	await _build("pier")
	await _click(Vector2(107, 18))
	await _click(Vector2(124, 20))
	check(_count("pier") == 1, "a pier from the curved edge")
	await _build("dockhouse")
	await _click(Vector2(105.5, 28))
	check(_count("dockhouse") == 1, "a dockhouse against it")
	await _frames(6)
	var sea: Vector2 = f.quays().seaward(f.services.filter(func(s): return str(s.kind) == "dockhouse")[0].at) if _count("dockhouse") == 1 else Vector2.ZERO
	check(sea != Vector2.ZERO, "the dockhouse touches the edge")
	await m.play("play_test")._in_key(KEY_ESCAPE)


## By the panel of each thing, as a player does.
func _take_away() -> void:
	await _look(Vector2(103, 18))
	await m.play("play_test")._in_key(KEY_ESCAPE)
	await _away(Vector2(103.5, 12))
	check(_quays().size() == 1 and _count("pier") == 1, "a quay with a pier on it stays, and so does the pier")
	await _away(Vector2(113, 18.7))
	check(_count("pier") == 0, "the pier goes")
	await _away(Vector2(110.5, 29.5))
	check(_count("dockhouse") == 0, "the dockhouse goes")
	await _away(Vector2(103.5, 12))
	check(_quays().is_empty(), "then the quay goes")


func _away(q: Vector2) -> void:
	await _click(q)
	await _frames(4)
	for b in _buttons("Delete (").slice(0, 1):
		await m.play("play_test")._in_click(b.get_global_rect().get_center())
		await _frames(4)
		if f.game_ui.get_node_or_null("AskBox") != null:           # N32: the question before it goes
			await m.play("play_test")._in_press("Answer0", f.game_ui.get_node("AskBox"))
	await _frames(6)
	await m.play("play_test")._in_key(KEY_ESCAPE)


func _draw_out() -> void:
	var Q = f.quays()
	await _look(Vector2(105, -30))
	await _build("quay")
	await _click(Vector2(127, -36))                               # G7: far out at sea: the nearest place where a quay's edge may stand
	check(Q.pts.size() == 1 and (Q.pts[0] as Vector2).distance_to(Vector2(127, -36)) > 3.0 and _may_stand(Q.pts[0]), "a click far out at sea counts as the nearest place that will do")
	await m.play("play_test")._in_key(KEY_BACKSPACE)
	check(Q.pts.is_empty(), "Backspace takes the first click back too")
	await _click(OUT[0])
	if Q.curved:
		await m.play("play_test")._in_press("Quay_straight")
	for q in OUT.slice(1):
		await _click(q)
	await m.play("play_test")._in_click(_at(OUT[3]), MOUSE_BUTTON_RIGHT)
	await _frames(6)
	check(_quays().size() == 1, "a right-click builds a quay out over the water")
	if _quays().is_empty():
		return
	var s: Dictionary = _quays()[0]
	check((s.turns as Array).size() == 2 and s.pts.size() == 4, "its corners are corners")
	check(PlotField.height_raw(110.0, -30.0) < -1.0 and Quay.away(s.poly, Vector2(110.0, -30.0)) == 0.0, "there is paving where the sea was")
	check(absf(f.walk_y(Vector2(109, -30)) - float(s.y_deck)) < 0.05, "people walk on it at its height")
	check(Q.joined(s) and not str(f.note).contains(str(Quay.cfg.words.no_way)), "the lane behind it leads on to it")
	var D: Array = Q.doors(s)
	check(D.size() == 1 and float(D[0][2].steps_from) < float(D[0][2].on), "by a flight of steps that begins on the paving, for the land behind stands higher")
	await _on_foot(Vector2(94.9, -36), Vector2(108, -30))
	await m.play("play_test")._in_key(KEY_ESCAPE)
	await _click(Vector2(107.5, -30))
	await _frames(4)
	var paid: Dictionary = Quay.back(s.paid, float(Coin.cfg.refund_share))
	check(_buttons("Delete (%d stone + %d coin back)" % [int(paid.stone), int(paid.coin)]).size() == 1, "its panel's button says what comes back")
	await m.play("play_test")._in_key(KEY_ESCAPE)


## G7: two clicks far up on the land: the quay stands back from the water, on dry ground, with its edge as a low wall, and no boat ties up on the land.
func _set_back() -> void:
	var Q = f.quays()
	f.remove_service(_quays()[0].at, _quays()[0])
	await _look(Vector2(101, 12))
	await _build("quay")
	for q in [Vector2(94, 4), Vector2(94, 22)]:
		await _click(q)
	check(Q.pts.size() == 2 and Q.pts.all(func(p): return _may_stand(p) and PlotField.height_raw(p.x, p.y) > 0.3), "clicks far up on the land come down to where its edge may stand, still on dry ground")
	check(Q.words(Q.plan).contains(str(HarbourMaster.cfg.words.room_dry)), "while it is drawn the game says that no boats can tie up there")
	await m.play("play_test")._in_key(KEY_ENTER)
	await _frames(6)
	check(_quays().size() == 1, "a quay set back from the water can be built")
	if _quays().is_empty():
		return
	var s: Dictionary = _quays()[0]
	check(f.moorings().room_words(Q.hosts(s)) == str(HarbourMaster.cfg.words.room_dry), "and no boat ties up on dry land")
	var foot := 0.0                                               # its edge stands over the ground before it: a low wall, never a hole
	for i in s.pts.size() - 1:
		for t: float in [0.1, 0.5, 0.9]:
			var e: Vector2 = (s.pts[i] as Vector2).lerp(s.pts[i + 1], t)
			foot = maxf(foot, float(s.y_deck) - PlotField.height_raw(e.x + 0.6, e.y))
	check(foot > 0.0 and foot < 2.5, "a low wall in front of it (%.1f m at most)" % foot)
	check(Q.joined(s), "the lane behind it leads on to it")
	await _on_foot(Vector2(91.9, 0), Vector2(98.5, 12))
	# and from the middle of its paving out over the water in front
	await _build("quay")
	for q in [Vector2(98.6, 13), Vector2(107, 13), Vector2(107, 24)]:
		await _click(q)
	check(str(Q.plan.get("why", "")) == "", "a quay may begin in the middle of one that stands, and go out from there")
	await m.play("play_test")._in_key(KEY_ENTER)
	await _frames(6)
	check(_quays().size() == 2, "it is built")
	if _quays().size() == 2:
		check(Q.joined(_quays()[1]), "and people get on to it from the one behind")
		f.remove_service(_quays()[1].at, _quays()[1])
	await m.play("play_test")._in_key(KEY_ESCAPE)


## G7: may the edge of a quay stand here: not too high on the land, not too far out, not too deep?
func _may_stand(p: Vector2) -> bool:
	var h := PlotField.height_raw(p.x, p.y)
	return h <= float(Quay.cfg.edge_land) + 0.02 and h >= -float(Quay.cfg.max_depth) and (h >= 0.0 or not is_inf(Quay._to_land(p, func(q: Vector2) -> float: return PlotField.height_raw(q.x, q.y)).x))


## People walk from a spot on a lane to one on a quay: by a short way, up and down its steps, never dropping or jumping.
func _on_foot(from: Vector2, to: Vector2) -> void:
	var p: PackedVector2Array = f.track_way(from, to)
	var far := 0.0
	var jump := 0.0
	var was := 0.0
	for i in p.size() - 1:
		var cuts := maxi(1, ceili(p[i].distance_to(p[i + 1]) / 0.1))
		for k in range(0 if i == 0 else 1, cuts + 1):
			var y: float = f.walk_y(p[i].lerp(p[i + 1], float(k) / cuts))
			jump = maxf(jump, absf(y - was) if i + k > 0 else 0.0)
			was = y
		far += p[i].distance_to(p[i + 1])
	check(p.size() > 1 and far < from.distance_to(to) * 1.5, "a short way on foot (%.1f m for %.1f)" % [far, from.distance_to(to)])
	check(p.size() > 1 and jump < 0.22, "one step at a time (G1: people stand on the treads, up to 21 cm each), with no drop (%.2f m at most)" % jump)


## Every button on the screen whose words begin so.
func _buttons(t: String) -> Array:
	return m.get_tree().root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and str(b.text).strip_edges().begins_with(t))


## A quay that no lane touches says so; with a lane to its edge people walk on to it.
func _no_way_on() -> void:
	var Q = f.quays()
	f.remove_service(_quays()[0].at, _quays()[0])
	f.plots.remove_path(0)
	f.refresh()
	await _look(Vector2(103, 18))
	await _build("quay")
	for q in CURVE:
		await _click(q)
	await m.play("play_test")._in_key(KEY_ENTER)
	await _frames(6)
	var s: Dictionary = _quays()[0]
	check(not Q.joined(s) and str(f.note).contains(str(Quay.cfg.words.no_way)), "a quay that no lane touches says so")
	var on := Vector2(92, 13)                                     # from here straight to the paving
	while Quay.away(s.poly, on) > 0.3:
		on.x += 0.1
	f.plots.add_path([Vector2(80, 10), on], false)
	f.refresh()
	check(Q.joined(s), "a lane drawn to its edge leads on to it")
	await _on_foot(Vector2(84, 10.6), Vector2(104, 14))
	await _click(Vector2(104, 14))
	check(Q.pts.size() == 1, "a new quay may begin on one that stands (G7)")
	await m.play("play_test")._in_key(KEY_BACKSPACE)
	await _look(Vector2(103, 0))
	for q in [Vector2(102.4, 3.1), Vector2(102, -10)]:             # on along the shore, from close by its end
		await _click(q)
	check(Q.pts.size() == 2 and Q.pts[0] == s.pts[0], "a click close by the end of a quay goes on from that very end")
	await m.play("play_test")._in_key(KEY_ENTER)
	await _frames(6)
	check(_quays().size() == 2, "a second quay beside the first")
	if _quays().size() == 2:
		var p: PackedVector2Array = f.track_way(Vector2(105, 12), _quays()[1].at)
		var far := 0.0
		for i in p.size() - 1:
			far += p[i].distance_to(p[i + 1])
		check(Q.joined(_quays()[1]) and far < Vector2(105, 12).distance_to(_quays()[1].at) * 1.3, "people walk straight from one to the other")


func _pictures() -> void:
	m.get_viewport().disable_3d = true
	await _frames(3)
	Towns.book(0).purse = 9000
	for k in ["stone", "wood"]:
		Towns.book(0).stock[k] = 9000
	for one in QA.arg("quays").split("|", false):
		var clicks := []
		var bent := []
		for t in one.split(";"):
			var a := t.split(",")
			clicks.append(Vector2(float(a[0]), float(a[1])))
			bent.append(a.size() > 2 and a[2] == "c")
		var E := Quay.line(clicks, bent)
		print("Quay: '%s'" % f.quays().build(f.quays().look(E.pts, E.turns)))
		await _frames(1)
	for one in QA.arg("ramps").split("|", false):
		f.place_kind = "slipway"
		BoatRamp.done_at_once()                                    # N11: a ramp takes a day to build: not here
		print("Ramp: '%s'" % f.place_service("slipway", _spot(one, 0)))
	for one in QA.arg("piers").split("|", false):
		print("Pier: '%s'" % f.place_pier(f.pier_plan(_spot(one, 0), _spot(one, 2))))
	for one in QA.arg("houses").split("|", false):
		f.place_kind = "dockhouse"
		print("Dockhouse: '%s'" % f.place_service("dockhouse", _spot(one, 0)))
	f.refresh()
	QA.prep(m, float(QA.arg("hour", "11.5")))
	await _frames(10)
	m.get_viewport().disable_3d = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view="):
			var b := a.trim_prefix("--view=").split(",")
			QA.look(m, Vector3(float(b[1]), maxf(PlotField.height(float(b[1]), float(b[2])), 0.0), float(b[2])), float(b[3]), float(b[4]), float(b[5]))
			await QA.snap(m, "%s/%s.jpg" % [QA.arg("out", "/tmp/quays"), b[0]], int(QA.arg("frames", "5")))
			print("Picture: " + b[0])
	m.get_tree().quit()


func _spot(t: String, i: int) -> Vector2:
	var a := t.split(",")
	return Vector2(float(a[i]), float(a[i + 1]))
