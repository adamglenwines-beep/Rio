extends RefCounted
## FEAST1: the evening of lights on the water in a real town, in real frames, from the saved game on: who stands where, what is drawn, a load and a new game in the middle of it, and the morning after.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/feast.gd
## (Save `late` stands at dawn of such a day; with another save every evening is made one.)
##   --way=rules: only plays the day and night at a fixed picture time and prints what the game's rules made of it, one word a part: run it once like this and once with --nofeast, both with
##                 --fixed-fps 10 before the "--": the words have to be the same.
##   --way=close --at=537.2: closed by the window's cross at that second of the day (then the ways are being worked out; 606 = the lights are on the water). It says when it closes and when it is gone.
##   --way=button [--out=DIR]: the button in Test tools, with real clicks, on an evening that is not the year's one (--qasave=late: the day after); needs a window of 1280 x 720 (xvfb).
const QA := preload("res://tests/qa/qa.gd")
const SLOT := "feasttest"
static var stage := 0
static var was := {}
static var fails := 0
static var checks := 0
var m
var f


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("Feast: FAIL: ", what)


func _frames(n: int) -> void:
	for i in n:
		await Engine.get_main_loop().process_frame


func _until(clock: float) -> void:
	Growth.speed = "fastest"
	while Coin.clock < clock:
		await _frames(1)


func run(main) -> void:
	m = main
	f = m.field
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	if QA.arg("way") == "rules":
		await _rules()
		return
	Feast.ready()
	if QA.arg("way") == "close":
		await _until(float(QA.arg("at", "606")))
		print("Feast: closing at %.1f, %d jobs left, %d people out" % [Coin.clock, f.feast.jobs.size(), f.feast._folk.filter(func(e): return e[4]).size()])
		(Engine.get_main_loop() as SceneTree).root.close_requested.emit()
		return
	if QA.arg("way") == "button":
		if stage == 0:
			await _button()
		else:
			await _button_after_load()
		return
	if stage == 0:
		await _evening()
	elif stage == 1:
		await _loaded()
	else:
		await _new_game()


## How a plan reads, to hold two of them against each other.
func _words() -> Dictionary:
	var out := {}
	for tid in Feast.plans:
		var P: Dictionary = Feast.plans[tid]
		out[tid] = [P.groups.map(func(G): return [G.hid, G.fam, snappedf(G.t0, 0.01), snappedf(G.t1, 0.01), G.folk.map(func(F): return (F.at as Vector2).snappedf(0.01))]),
			P.lights.map(func(q): return [snappedf(q.t, 0.01), (q.from as Vector2).snappedf(0.01), snappedf(q.far, 0.01)]), P.lines.map(func(q): return (q.at as Vector3).snappedf(0.01))]
	return out


func _evening() -> void:
	await _frames(5)
	if not Feast.is_day(Records.today):
		Feast.cfg.every_evening = true
		f.feast._seen = -1
	await _until(200.0)
	var lines := 0
	for tid in Feast.plans:
		lines += (Feast.plans[tid].lines as Array).size()
	ok(lines > 0, "by noon the lanterns hang")
	ok(f.feast._folk.is_empty() and f.feast._halo != null and f.feast._halo.multimesh.visible_instance_count == 0, "nobody is down there and none is lit")
	await _until(Feast.bell() + 60.0)
	Growth.speed = "paused"
	await _frames(40)
	ok(f.feast.jobs.is_empty(), "all is worked out")
	var folk := 0
	var here := 0
	for tid in Feast.plans:
		folk += _look_at(tid, Feast.plans[tid])
	ok(folk >= 10, "people come: %d" % folk)
	for e in f.feast._folk:
		here += int(e[4])
	ok(here >= folk * 0.8, "and a minute after the bell most are on their way or there: %d of %d" % [here, folk])
	_drawn()
	was = {"words": _words(), "clock": Coin.clock}
	SaveGame.save(f, SLOT)
	stage = 1
	f.load_game(SLOT)


func _look_at(tid: int, P: Dictionary) -> int:
	var at := []
	var n := 0
	var things := Feast._things(f, P.front.mid, 60.0) if P.front.mid != Vector2.INF else []
	var boats := Feast._boats(f, P.front.mid, 60.0) if P.front.mid != Vector2.INF else []
	for G in P.groups:
		ok(Play.homes.has(G.hid) and int(G.fam) < int(Play.homes[G.hid]), "a family that lives here")
		for F in G.folk:
			n += 1
			var p: Vector2 = F.at
			ok(at.all(func(q): return (q as Vector2).distance_to(p) > 0.5), "nobody stands in anybody: %s" % p)
			at.append(p)
			ok(not Feast._in_a_boat(p, boats), "nobody stands in a boat: %s" % p)
			ok(not FootWays._in_walls(p, things, 0.2), "nobody stands in a wall: %s" % p)
			ok(not f.quays().at(p, 0.0).is_empty() if F.quay else f.height(p.x, p.y) > 0.05, "nobody stands in the water: %s %.2f" % [p, f.height(p.x, p.y)])
			OnQuay.ready()
			var q: Dictionary = f.quays().at(p, 0.0)
			if not q.is_empty():
				ok(not (OnQuay.keeps(f, q).blocks as Array).any(func(B): return str(B[3]) != "water" and Geometry2D.is_point_in_polygon(p, B[0])), "nor on what a quay keeps free: %s" % p)
	_lives(P)
	_go_free(P)
	for G in P.groups:
		for F in G.folk:
			for k in ["sets", "sits"]:
				if F.has(k):                                      # (nobody goes down a wall)
					var y := float(F.y)
					var steep := 0.0
					for i in range(1, int(float(F[k].ahead) / 0.1) + 1):
						var on: float = f.walk_y(F.at + (F.out as Vector2) * 0.1 * i)
						steep = maxf(steep, absf(on - y))
						y = on
					ok(steep < 0.25, "nobody goes down a wall to the water: %s %s, a step of %.2f" % [k, F.at, steep])
	for q in P.lights:
		for t: float in [0.0, 5.0, 11.0, 20.0, 33.0, 47.0, 60.0, 80.0, 100.0]:
			if float(q.t) + t > float(q.out):                      # (burnt down)
				break
			var p: Vector2 = Feast.light_at(q, float(q.t) + t)[0]
			ok(f.height(p.x, p.y) < -0.1 and f.feet().deck_at(p) < -100.0, "a light is on the water: %s %.2f" % [p, f.height(p.x, p.y)])
	if Feast.pieces(f, tid).any(func(s): return str(s.kind) == "quay"):
		ok(P.front.spots.any(func(s): return s.quay), "there is room to stand on the quay")
	ok(P.front.mid == Vector2.INF or P.lines.any(func(q): return q.low) or Feast.pieces(f, tid).is_empty(), "lanterns along the quay, the dock or the pier")
	ok(P.lines.all(func(q): return q.has("up") and q.has("t")), "every lantern knows when it is hung up and when it is lit")
	if n > 0:
		ok(not P.lights.is_empty(), "somebody sets a light on the water")
		ok(Feast.bell_hour(tid) > 19.0, "and the bell rings once more")
	print("Feast: town %d: %d people of %d families, %d lights on the water, %d lanterns" % [tid, n, P.groups.size(), P.lights.size(), P.lines.size()])
	return n


## FEAST2: what they do while they stand there, all evening long: nobody jumps from one posture to another, nobody steps into the water or into anybody, everybody stands again before they go home.
func _lives(P: Dictionary) -> void:
	var speed := Movers.speed_of("people")
	var did := {"sets": 0, "sits": 0, "clasp": 0, "acts": 0}
	var at := []
	var worst := 0.0
	var where := ""
	for G in P.groups:
		for F in G.folk:
			for k in did:
				did[k] += int(F.has(k) and (k != "acts" or not F.acts.is_empty()))
			var had := {}
			var a: float = float(G.t0) + (float(G.way.len) + float(F.behind)) / speed + 1.1
			var b: float = float(G.t1) + float(F.behind) / speed
			var t := a
			var least := INF
			while t < b:
				var eyes := Vector2.INF
				if int(F.eyes) >= 0 and t > float(P.lights[F.eyes].t) + 1.0:
					eyes = Feast.light_at(P.lights[F.eyes], t)[0]
				var h := FeastLife.how(F, t, eyes)
				var now := {h.from: 1.0 - float(h.on)}
				now[h.to] = float(now.get(h.to, 0.0)) + float(h.on)
				now["yaw"] = float(h.yaw)
				now["ahead"] = float(h.ahead)
				now["y"] = float(h.y)
				now["out"] = float(h.out)
				if not had.is_empty():
					for k in now.keys() + had.keys():
						var d := absf(float(now.get(k, 0.0)) - float(had.get(k, 0.0)))
						if k in ["left", "right", "clasp_left", "clasp_right", "sit_left", "sit_right", "rest_left", "rest_right", "lamp_left", "lamp_right"] and eyes != Vector2.INF and t < float(P.lights[F.eyes].t) + 1.2:
							continue                                    # (the moment their light begins to be there)
						if k in ["stand", "clasp", "sit", "rest", "lamp"] and eyes != Vector2.INF and t < float(P.lights[F.eyes].t) + 1.2:
							continue
						if d > worst:
							worst = d
							where = "%s at %.1f: %s, was %s" % [k, t, now, had]
				had = now
				var p: Vector2 = F.at + F.out * float(h.ahead)
				ok(f.quays().at(p, 0.0).size() > 0 if F.quay else f.height(p.x, p.y) > 0.02, "nobody steps into the water: %s" % p) if float(h.ahead) > 0.0 else null
				t += 0.05
			ok(float(had.get("ahead", 0.0)) == 0.0 and float(had.get("stand", 0.0)) + float(had.get("left", 0.0)) + float(had.get("right", 0.0)) + float(had.get("lamp", 0.0)) + float(had.get("lamp_left", 0.0)) + float(had.get("lamp_right", 0.0)) > 0.99,
				"and stands when they go home: %s" % had)
			if F.has("sits"):
				var p: Vector2 = F.at + F.out * float(F.sits.ahead)
				ok(at.all(func(q): return (q as Vector2).distance_to(p) > 0.5), "nobody sits in anybody: %s" % p)
				at.append(p)
	ok(worst < 0.2, "nobody jumps: %.2f in a twentieth of a second: %s" % [worst, where])
	ok(did.sets == P.lights.size() and did.sits > 0 and did.clasp > 0 and did.acts > 0, "they set lights, sit, hold their hands together, turn to each other: %s" % did)
	print("Feast: what they do: %s, quickest change %.2f" % [did, worst])


## FEAST2, third round: on their way there and home they go through nobody who stands there, and families do not walk in one another (a brush of the sleeve now and then may be).
func _go_free(P: Dictionary) -> void:
	var B := FeastPass.new(f)
	for G in P.groups:
		B.family(G)
	var at := {}                                               # every half second: where they walk
	for k: Vector3i in B.moves:
		(at.get_or_add(k.z, []) as Array).append_array(B.moves[k])
	var many := 0
	var through := 0
	var beside := 0
	for k: int in at:
		var L: Array = at[k]
		many += L.size()
		for i in L.size():
			for j in i:
				beside += int((L[i][0] as Vector2).distance_to(L[j][0]) < 0.25)
			for x in B.still.values():
				for e in x:
					through += int(k * Feast.TICK > float(e[1]) + 1.0 and k * Feast.TICK < float(e[2]) - 1.0 and (L[i][0] as Vector2).distance_to(e[0]) < 0.25)
	ok(many == 0 or float(through) / many < 0.01 and float(beside) / many < 0.02, "they go through nobody: of %d places on their ways %d in somebody who stands there, %d in one another" % [many, through, beside])
	print("Feast: on their way: %d places, %d in somebody who stands there, %d in one another" % [many, through, beside])


## What it costs in things to draw: one of each kind for all towns, one rope mesh a town, at most three real lights, no shadow from any.
func _drawn() -> void:
	var lamps: Array = f.feast.find_children("*", "OmniLight3D", true, false)
	var many: Array = f.feast.get_children().filter(func(n): return n is MultiMeshInstance3D)
	var ropes: Array = f.feast.find_children("*", "MeshInstance3D", true, false)
	ok(many.size() == 3 and ropes.size() <= Feast.plans.size(), "three kinds of picture and the ropes: %d, %d" % [many.size(), ropes.size()])
	ok(lamps.size() <= 3 and not lamps.any(func(l): return l.shadow_enabled), "at most three real lights, without shadow: %d" % lamps.size())
	ok(f.feast.folk.get_child_count() == 6, "and the people who stand there: men and women, near, their shadow, far: %d" % f.feast.folk.get_child_count())
	ok((many + ropes).all(func(g): return g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "nothing of the lanterns throws a shadow")


func _loaded() -> void:
	if QA.arg("set") != "" or not Feast.is_week(Records.today):
		Feast.cfg.every_evening = true
	f.feast._seen = -1
	Growth.speed = "slow"
	var t0 := Time.get_ticks_msec()
	while (Feast.plans.is_empty() or not f.feast.jobs.is_empty()) and Time.get_ticks_msec() - t0 < 60000:
		await _frames(1)
	print("Feast: after a load it stands again %.1f s of the game later" % (Coin.clock - float(was.clock)))
	var now := _words()
	ok(not now.is_empty(), "loaded in the middle of it: it goes on")
	for tid in now:
		for i in 3:
			ok(str(now[tid][i]) == str(was.words[tid][i]), "after a load everybody and every light is where they were: town %d %s: %s and before %s" % [tid, ["people", "lights", "lanterns"][i], str(now[tid][i]).left(300), str(was.words[tid][i]).left(300)])
	if stage == 1:
		stage = 2
		await _until(Feast.bell() + 90.0)
		var day := Records.today
		Growth.speed = "fastest"
		while Records.today == day:
			await _frames(1)
			if Coin.clock > 716.0 and f.feast._folk.any(func(e): return e[4]):
				ok(false, "at dawn somebody is still out")
				break
		await _frames(5)
		Feast.cfg.every_evening = false
		f.feast._seen = -1
		await _frames(30)
		ok(f.feast.get_child_count() == 0 and not f.movers.more.is_valid() and Feast.plans.is_empty() and f.feast.jobs.is_empty(), "the next day nothing of it is left")
		if Feast.is_week(day):
			var said := []
			for tid in TownBook.books:
				said.append_array(TownBook.entries(tid).filter(func(e): return str(e.kind) == "feast"))
			ok(said.size() == 1, "the town's book has its line: %s" % [said])
		f.load_game(SLOT)


func _new_game() -> void:
	if not Feast.is_week(Records.today):
		Feast.cfg.every_evening = true
	f.feast._seen = -1
	Growth.speed = "slow"
	var t0 := Time.get_ticks_msec()
	while (Feast.plans.is_empty() or not f.feast.jobs.is_empty()) and Time.get_ticks_msec() - t0 < 60000:
		await _frames(1)
	await _frames(10)
	ok(not f.feast._folk.is_empty(), "it is on again")
	f.new_game()
	await _frames(20)
	ok(f.feast.get_child_count() == 0 and f.feast._folk.is_empty() and Feast.plans.is_empty(), "a new game in the middle of it: nothing of it stays")
	_drop_save()
	print("Feast: %d checks, %d failed: %s" % [checks, fails, "PASS" if fails == 0 else "FAIL"])
	m.get_tree().quit(1 if fails > 0 else 0)


func _drop_save() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveGame.path(SLOT)))


func _rules() -> void:
	await _frames(5)
	var day := Records.today
	Growth.speed = "fast"
	while Records.today == day or Coin.clock < 60.0:
		await _frames(1)
	Growth.speed = "paused"
	var D := SaveGame.collect(f, true)
	for k in D:
		if not str(k) in ["when", "camera", "book", "town_book"]:
			print("Rules: %s %s" % [k, str(D[k]).md5_text().left(10)])
	for k in D.get("ways", {}):
		print("Rules: ways/%s %s" % [k, str(D.ways[k]).md5_text().left(10)])
	for k in D.get("ways", {}).get("land", {}):               # (the kept ways: in the order in which they were asked for, and that is another one in every run; so once more, sorted)
		var V = D.ways.land[k]
		if V is Dictionary:
			var L := (V as Dictionary).keys().map(func(q): return "%s = %s" % [q, V[q]])
			L.sort()
			print("Rules: sorted ways/land/%s: %d %s" % [k, L.size(), str(L).md5_text().left(10)])
	print("Rules: played from week %d to %d" % [day, Records.today])
	m.get_tree().quit()


# ---------------------------------------------------------------- the button

func _click(c: Control) -> void:
	var at: Vector2 = m.get_viewport().get_screen_transform() * c.get_global_rect().get_center()
	for down in [null, true, false]:
		var ev: InputEventMouse = InputEventMouseMotion.new() if down == null else InputEventMouseButton.new()
		if down != null:
			(ev as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
			(ev as InputEventMouseButton).pressed = down
			ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		ev.position = at
		ev.global_position = at
		Input.parse_input_event(ev)
		await _frames(2)


func _open_look() -> Button:
	var u: GameUI = f.game_ui
	u.set_test(true)
	u.test_tabs.current_tab = u.test_tabs.get_node("Look").get_index()
	(f.feast.btn.get_parent().get_parent() as ScrollContainer).ensure_control_visible(f.feast.btn)
	await _frames(6)
	return f.feast.btn


func _button() -> void:
	if DisplayServer.get_name() == "headless":
		m.get_window().size = Vector2i(1600, 900)
	Growth.speed = "fastest"
	while Feast.is_week(Records.today) or Coin.clock > 400.0:   # (`late` stands at the year's own evening: the day after it)
		await _frames(1)
	await _until(300.0)
	Growth.speed = "slow"
	await _frames(10)
	var day := Records.today
	ok(not Feast.is_day(day) and f.feast.get_child_count() == 0, "week %d has no such evening" % day)
	var b := await _open_look()
	ok(b.get_index() == b.get_parent().get_node("LightBeforeButton").get_index() + 1 and b.text.ends_with(": off "), "it stands below the light's: %s" % b.text)
	f.feast.longest_us = 0
	await _click(b)
	ok(Feast.is_day(day) and b.text.ends_with(": on "), "a click in the afternoon: %s (under the mouse: %s, the button at %s in %s)" % [b.text, m.get_viewport().gui_get_hovered_control(), b.get_global_rect(), m.get_viewport().get_visible_rect()])
	var n := 0
	while (Feast.plans.is_empty() or not f.feast.jobs.is_empty()) and n < 3000:
		n += 1
		await _frames(1)
	ok(not Feast.plans.is_empty() and n > 20, "the plan for this evening is made, in %d pictures" % n)
	print("Feast: by the button in week %d: worked out in %d pictures, the longest piece %.1f ms" % [day, n, f.feast.longest_us / 1000.0])
	if QA.arg("out") != "":
		m.get_viewport().disable_3d = false
		var img: Image = await QA.snap(m, QA.arg("out") + "/button-whole.jpg", 2)
		var rect: Rect2 = (m.get_viewport().get_screen_transform() * b.get_global_rect()).grow_individual(320.0, 75.0, 170.0, 110.0)
		img = img.get_region(Rect2i(rect).intersection(Rect2i(Vector2i.ZERO, img.get_size())))
		img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_CUBIC)
		img.save_jpg(QA.arg("out") + "/button.jpg", 0.92)
		m.get_viewport().disable_3d = true
	f.game_ui.set_test(false)
	await _until(Feast.bell() + 60.0)
	Growth.speed = "slow"
	await _frames(20)
	var folk := 0
	for tid in Feast.plans:
		folk += _look_at(tid, Feast.plans[tid])
	ok(folk >= 10 and f.feast._folk.any(func(e): return e[4]), "they come: %d" % folk)
	_drawn()
	await _until(Feast.bell() + 172.0)
	ok(Records.today == day and not f.feast._folk.any(func(e): return e[4]), "and they are home before dawn")
	Growth.speed = "paused"
	b = await _open_look()
	await _click(b)
	await _frames(3)
	ok(b.text.ends_with(": off ") and f.feast.get_child_count() == 0 and Feast.plans.is_empty() and not f.movers.more.is_valid(), "a click takes it all away: %s" % b.text)
	await _click(b)
	await _frames(40)
	ok(b.text.ends_with(": on, from tomorrow ") and f.feast.get_child_count() == 0 and f.feast.jobs.is_empty(), "after the bell it counts from tomorrow: %s" % b.text)
	Growth.speed = "fastest"
	while Records.today == day or Coin.clock < 200.0:
		await _frames(1)
	ok(b.text.ends_with(": on ") and not Feast.plans.is_empty(), "the next day it is there: %s" % b.text)
	for tid in TownBook.books:
		for e in TownBook.entries(tid):
			ok(str(e.kind) != "feast" or Feast.is_week(int(e.week)), "the town's book does not write of it: %s" % e)
	Growth.speed = "paused"
	SaveGame.save(f, SLOT)
	stage = 3
	f.load_game(SLOT)


func _button_after_load() -> void:
	await _frames(40)
	var b := await _open_look()
	ok(bool(Feast.cfg.every_evening) and b.text.ends_with(": on ") and Feast.is_day(Records.today), "a load leaves it on: %s" % b.text)
	f.new_game()
	await _frames(10)
	f.feast.say()
	ok(bool(Feast.cfg.every_evening) and b.text.ends_with(": on, but no church or chapel here "), "a new game too, and it says why there is nothing to see: %s" % b.text)
	_drop_save()
	print("Feast: %d checks, %d failed: %s" % [checks, fails, "PASS" if fails == 0 else "FAIL"])
	m.get_tree().quit(1 if fails > 0 else 0)
