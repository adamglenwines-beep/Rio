extends SceneTree
## Tests for the evening of lights on the water (scripts/feast.gd; FEAST1). Run from the repo root:
##   godot --headless --path godot -s tests/feast_test.gd
## Which evening it is, that everybody goes out after the bell and is home before dawn, that nobody and no light jumps, that a light stays where there is water, and what the town's book says of it.
## The whole evening in a real town: tests/qa/feast.gd.

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	Feast.ready()
	Households.ready()
	RealCarry.ready()                                          # (as the game sets it up: a day of twelve minutes)
	RealCarry.on = true
	RealCarry.apply()
	when()
	button()
	the_night()
	walking()
	lights()
	life()
	free_ways()
	past()
	lanterns()
	book()
	print("feast: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func when() -> void:
	var on := range(1, 161).filter(func(d): return Feast.is_day(d))
	ok(on == [7, 23, 39, 55, 71, 87, 103, 119, 135, 151], "once a year, in the third week of summer: %s" % [on])
	Feast.cfg.on = false
	ok(not range(1, 40).any(func(d): return Feast.is_day(d)), "switched off, there is none")
	Feast.cfg.on = true
	Feast.cfg.every_evening = true
	ok(range(1, 20).all(func(d): return Feast.is_day(d)), "to look at it: every evening")
	Feast.cfg.every_evening = false


## The button in Test tools.
func button() -> void:
	var f := FakeTown.new()
	Records.today = 20
	Coin.clock = 100.0
	ok(not Feast.is_day(20) and Feast.button_words(f, 0).ends_with(": off"), "off, and week 20 is not its week")
	Feast.by_button(true)
	ok(Feast.is_day(20) and Feast.is_day(21), "switched on in the morning: this evening, and the next")
	ok(Feast.button_words(f, 0).ends_with("on, but no church or chapel here"), Feast.button_words(f, 0))
	f.services = [{"kind": "chapel", "at": Vector2.ZERO, "town": 0, "site": {}}]
	ok(Feast.why_not(f, 0) == "no_church" and not Feast.may(f, 0), "one still being built is none")
	f.services = [{"kind": "chapel", "at": Vector2.ZERO, "town": 0}, {"kind": "dock", "at": Vector2(9, 0), "town": 0}]
	Play.homes = {"a": 3}
	Play.home_town = {"a": 0}
	ok(Feast.button_words(f, 0).ends_with("on, but fewer than 4 families here") and not Feast.may(f, 0), Feast.button_words(f, 0))
	Play.homes = {"a": 4}
	ok(Feast.button_words(f, 0).ends_with(": on") and Feast.may(f, 0), Feast.button_words(f, 0))
	Feast.plans = {0: {"front": {"spots": []}}}
	ok(Feast.button_words(f, 0).ends_with("on, but no room by the water here"), Feast.button_words(f, 0))
	Feast.plans = {0: {"front": {"spots": range(20)}, "ways": {}}}
	ok(Feast.button_words(f, 0).ends_with("on, but nobody lives near the water here"), Feast.button_words(f, 0))
	Feast.plans = {}
	Feast.by_button(false)
	ok(not Feast.is_day(20) and Feast.is_day(23), "off again: only the one of the year")
	Coin.clock = Feast.bell() + 1.0
	Feast.by_button(true)
	ok(not Feast.is_day(20) and Feast.is_day(21) and Feast.button_words(f, 0).ends_with(": on, from tomorrow"), "after the bell: from tomorrow: " + Feast.button_words(f, 0))
	Records.today = 21
	ok(Feast.button_words(f, 0).ends_with(": on"), "and the next day it is simply on")
	Records.today = 23
	Feast.by_button(false)
	Feast.by_button(true)
	ok(Feast.is_day(23) and Feast.button_words(f, 0).ends_with(": on"), "the evening of the year is not lost by it")
	Records.today = 20
	Feast.by_button(false)
	Feast.by_button(true)
	Feast.forget()
	ok(Feast.cfg.every_evening and Feast.is_day(20), "a new game or a load leaves it on")
	Feast.known = {0: {"day": 20, "from": 0.0, "rest": true}, 1: {"day": 23, "from": 0.0, "rest": true}}
	ok(Feast.for_book(0, 20).is_empty() and not Feast.for_book(1, 23).is_empty(), "the book writes of the evening of the year only")
	Feast.forget()
	Feast.by_button(false)
	Play.homes = {}
	Play.home_town = {}
	Coin.clock = 0.0


class FakeTown:
	var services := []


func the_night() -> void:
	var T: Dictionary = Feast.cfg.times
	var dawn := float(Coin.cfg.rent.every_seconds)
	ok(absf(Coin.hour(Feast.bell() / dawn) - 18.4) < 0.01, "it begins with the evening bell: %.2f" % Coin.hour(Feast.bell() / dawn))
	ok(Feast.bell() + float(T.home[1]) + float(Feast.cfg.folk.far_s) + 4.0 < dawn, "whoever goes home last and has the farthest to go is there before dawn")
	ok(Feast.first_light() + float(T.lights) + float(Feast.cfg.water.lower_s) < Feast.bell() + float(T.home[0]), "the last light is on the water before the first go home")
	ok(Feast.bell() + float(T.burnt[1]) < dawn and Feast.bell() + float(T.out[1]) < dawn, "all lights are out before dawn")
	ok(float(T.up[0]) > 6.0 and float(T.up[1]) < 12.0 and float(T.down[1]) < 30.0, "the lines are hung up that morning and gone the next")
	ok(Feast.bell_hour(0) == -1.0, "no feast, no bell")
	Feast.plans = {3: {"lights": []}, 4: {"lights": [{}]}}
	ok(Feast.bell_hour(3) == -1.0, "no light on the water, no bell")
	ok(absf(Feast.bell_hour(4) - Coin.hour(Feast.first_light() / dawn)) < 0.01 and Feast.bell_hour(4) > 19.0, "it rings once more with the first light")
	Feast.forget()
	ok(Feast.plans.is_empty() and Feast.known.is_empty(), "a new game knows nothing of it")


func walking() -> void:
	var speed := Movers.speed_of("people")
	var bell := Feast.bell()
	for far: float in [5.0, 40.0, float(Feast.cfg.folk.far_s) * speed]:
		var G := {"way": {"len": far}, "t0": bell + 3.0, "t1": bell + float(Feast.cfg.times.home[1])}
		for behind: float in [0.0, 1.1, 2.4]:
			var F := {"behind": behind}
			var was := {}
			var jump := 0.0
			var turn := 0.0
			var stood := 0
			var t := bell - 5.0
			while t < 719.0:
				var w := Feast.where(G, F, t, speed)
				ok(t > bell or w.is_empty(), "nobody is out before the bell") if not w.is_empty() and t <= bell else null
				if not w.is_empty() and not was.is_empty():
					jump = maxf(jump, absf(float(w.s) - float(was.s)))
					turn = maxf(turn, absf(float(w.k) - float(was.k)))
				elif not w.is_empty():
					jump = maxf(jump, float(w.s))                  # (they come out of their door)
				elif not was.is_empty():
					jump = maxf(jump, float(was.s))                # (and go in by it)
				stood += int(not w.is_empty() and bool(w.still))
				was = w
				t += 0.1
			ok(was.is_empty(), "home before dawn: %.0f m" % far)
			ok(jump < speed * 0.1 * 1.6, "nobody jumps along the way: %.2f m in a tenth of a second" % jump)
			ok(turn < 0.12, "nor from the way to their own place: %.2f" % turn)
			ok(stood > 100, "and they stand a while: %d" % stood)


## FEAST2, third round: who comes does not go through those who stand there, and families do not walk in one another.
func free_ways() -> void:
	var P := {"taken": PackedVector2Array([Vector2(0, 5)]), "moves": {}}
	ok(not Feast._passes(P, Vector2.ZERO, Vector2(0.2, 9.0)) and Feast._passes(P, Vector2.ZERO, Vector2(2.0, 9.0)), "a way through somebody is none, one beside them is")
	var W := {"path": PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(20, 0)]), "cum": PackedFloat32Array([0, 10, 20]), "ys": PackedFloat32Array([0, 1, 2]), "len": 20.0, "room": [PackedFloat32Array([1, 1, 1]), PackedFloat32Array([1, 1, 1])]}
	var own := Feast.joined(W, 1, {"path": PackedVector2Array([Vector2(10, 0), Vector2(13, 4)]), "cum": PackedFloat32Array([0, 5]), "ys": PackedFloat32Array([1, 0.5]), "len": 5.0, "room": [PackedFloat32Array([0, 0]), PackedFloat32Array([0, 0])]})
	ok(own.path == PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(13, 4)]) and own.cum == PackedFloat32Array([0, 10, 15]) and own.ys == PackedFloat32Array([0, 1, 0.5]) and own.len == 15.0 and own.room[1].size() == 3, "their own way: the family's, and then to their place: %s" % own)
	var speed := Movers.speed_of("people")
	var groups := []
	for i in 6:
		var G := {"hid": "h%d" % i, "fam": 0, "way": W, "folk": [{"behind": 0.0, "leaves": 2, "len": 20.0 + i}, {"behind": 0.9, "leaves": 2, "len": 23.0}]}
		G["t0"] = Feast._slot(P, G, 600.0, 580.0, 60.0, false)
		groups.append(G)
	var gone := groups.map(func(G): return float(G.t0))
	gone.sort()
	ok(range(1, 6).all(func(i): return (gone[i] - gone[i - 1]) * speed > 1.2), "six families who would set out together go one after the other: %s" % [gone])
	P["groups"] = groups
	for k in 6:
		Feast._goes_home(P, k)
	ok(range(1, 6).all(func(i): return groups[i].t1 < groups[i - 1].t1), "who came last goes first: %s" % [groups.map(func(G): return G.t1)])
	for G in groups:
		var a: Dictionary = G.folk[0]
		var b: Dictionary = G.folk[1]
		var t := float(G.t1) + 9.0 / speed
		ok(absf(absf(Feast.where(G, a, t, speed).s - Feast.where(G, b, t, speed).s) - 0.9) < 0.001, "on the lane the family is together again, though one had farther to it")


class FakeShore:
	var wall := []
	func walk_y(p: Vector2) -> float:
		return 0.0 if p.y < 1.0 else -3.0                          # (a quay's edge a metre to the one side)
	func feet() -> FakeShore:
		return self
	var _solid: Array:
		get:
			return wall
	func depth(_p) -> float:
		return 0.0


## And whoever still works goes round them.
func past() -> void:
	var path := PackedVector2Array()
	var cum := PackedFloat32Array()
	for i in 41:
		path.append(Vector2(i * 0.5, 0.0))
		cum.append(i * 0.5)
	var ys := PackedFloat32Array()
	ys.resize(41)
	var W := {"path": path, "cum": cum, "ys": ys, "len": 20.0}
	for kind: String in ["people", "mule", "cart"]:
		for back: bool in [false, true]:
			for at: Vector2 in [Vector2(10, 0.1), Vector2(10, -0.2)]:
				var f := FakeShore.new()
				var B := FeastPass.new(f)
				var F := {"at": at, "child": false}
				B._stands([at, 0.0, 100.0, 0.22, F])
				var J := B.way(W, 10.0, 0.7, back, 0.0, kind, 1, 0.0)
				var n := 0
				while not B.goes_on(J) and n < 99:
					n += 1
				var out: PackedFloat32Array = J.out
				ok(out.size() > 80 and B.tight == 0, "%s, back %s: there is a way past %s" % [kind, back, at])
				var near := INF
				var edge := -INF
				var jump := 0.0
				for q in 80:
					var side := out[q] * (-1.0 if back else 1.0)
					near = minf(near, Vector2(q * 0.25, side).distance_to(at))
					edge = maxf(edge, side)
					jump = maxf(jump, absf(out[q + 1] - out[q]))
				var wide: float = Feast.cfg["pass"].body[kind][0]
				ok(near > wide + 0.18, "%s goes past %s, not through: %.2f m" % [kind, at, near])
				ok(edge + wide < 1.0, "and not over the quay's edge: %.2f" % edge)
				ok(jump < 0.101 and absf(out[0]) < 0.01 and absf(out[80]) < 0.01, "softly, and on his own way before and after: %.2f" % jump)
				ok(F.has("passes") and absf(float(F.passes[0][0]) - (10.0 + 10.0 / 0.7)) < 0.6, "whoever is passed closely turns the head: %s" % [F.get("passes")])
	var B := FeastPass.new(FakeShore.new())
	B._stands([Vector2(10, 0), 0.0, 12.0, 0.22, {"at": Vector2(10, 0), "child": false}])
	ok((B.way(W, 10.0, 0.7, false, 0.0, "people", 1, 0.0).out as PackedFloat32Array).is_empty(), "who has gone by then is in nobody's way")
	# a lane between two walls, a mule comes up behind somebody: there is no room to get past, so that one goes to the other side
	var f := FakeShore.new()
	for y: float in [1.0, -1.0]:
		var wall := PackedVector2Array([Vector2(-5, y), Vector2(25, y), Vector2(25, y * 1.5), Vector2(-5, y * 1.5)])
		f.wall.append([Quay.box_of(wall).grow(1.0), wall])
	B = FeastPass.new(f)
	var P := {"at": Vector2(40, 0), "child": false, "way": W, "len": 20.0, "fade": 1.0, "by": 0.0, "no": 3}
	B._walks(P, 8.0, 8.0 + 20.0 / 0.7, 0.22, 0.7, false)
	var J := B.way(W, 10.0, 0.8, false, 0.0, "mule", 2, 0.0)
	while not B.goes_on(J):
		pass
	ok(J.left.keys() == ["3false"], "a mule cannot get past in a narrow lane: %s" % [J.get("left")])
	var B2 := B.seen_by_them(J, 10.0, 0.8)
	var K := B2.way(W, 8.0, 0.7, false, 0.0, "people", 0, 0.0, P)
	while not B2.goes_on(K):
		pass
	var near := INF
	for q in range(20, 80):
		var t := 8.0 + q * 0.25 / 0.7
		var s := (t - 10.0) * 0.8
		var on := clampf(q * 0.25 - s, -0.75, 0.75)
		near = minf(near, Vector2(q * 0.25 - s - on, (K.out[q] if not K.out.is_empty() else 0.0) - Walker.past_at(J.by, s)).length())
	ok(near > 0.36, "so the other goes to the side: %.2f m between their middles" % near)
	var w := Walker.new()
	w.takes(W)
	w.goes_to(5.0, false, false)
	var was := w.where.origin
	w.round_out.resize(82)
	w.round_out.fill(0.5)
	w.goes_to(5.0, false, false)
	ok(absf(w.where.origin.distance_to(was) - 0.5) < 0.001 and w.at == Vector2(5, 0), "only the figure goes to the side: %s" % w.where.origin)
	var F := {"at": Vector2.ZERO, "y": 0.0, "out": Vector2(0, 1), "face": Vector2(0, 1), "lamp": false, "acts": [], "passes": [[100.0, Vector2(1, 0)]]}
	ok(FeastLife.how(F, 100.0, Vector2.INF).to == "left" and FeastLife.how(F, 100.0, Vector2.INF).on > 0.6 and FeastLife.how(F, 103.0, Vector2.INF).on == 0.0, "the head turns to him, and back")


func lights() -> void:
	var q := {"t": 570.0, "from": Vector2(10, 5), "dir": Vector2(0, 1), "far": 20.0, "slows": 30.0, "sway": 0.8, "phase": 1.0, "out": 690.0, "seed": 0.3}
	ok(float(Feast.light_at(q, 570.0 - float(Feast.cfg.water.hand_s))[2]) < 0.001 and float(Feast.light_at(q, 569.9)[2]) > 0.9 and float(Feast.light_at(q, 569.9)[1]) == 0.0, "lit in the hand, just before it is set")
	ok((Feast.light_at(q, 570.0)[0] as Vector2).distance_to(q.from) < 0.01, "put down where they stand")
	var was: Vector2 = q.from
	var fast := 0.0
	var gone := 0.0
	for i in 150:
		var p: Vector2 = Feast.light_at(q, 570.0 + i)[0]
		fast = maxf(fast, p.distance_to(was))
		gone = p.distance_to(q.from)
		ok(p.y - 5.0 < 20.01, "never farther than there is water: %s" % p) if p.y - 5.0 >= 20.01 else null
		was = p
	ok(fast < 0.9 and fast > 0.1, "it drifts, it does not sail: %.2f m a second at most" % fast)
	ok(gone > 15.0, "and gets out into the bay: %.1f m" % gone)
	ok(float(Feast.light_at(q, 691.0)[2]) == 0.0 and float(Feast.light_at(q, 640.0)[2]) == 1.0, "it burns until it is burnt down")
	var a := Feast.light_at(q, 612.3)
	ok(a == Feast.light_at(q.duplicate(true), 612.3), "where it is hangs on the clock alone: after a load it is there again")
	# the breeze (FEAST2)
	q["flow"] = float(Feast.cfg.water.flow_m)
	q["wind"] = 1.3
	var near := q.duplicate()
	near.from = Vector2(10.8, 5.0)
	was = q.from
	fast = 0.0
	var apart := [INF, 0.0]
	for i in 230:
		var t := 570.0 + i * 0.5
		var p: Vector2 = Feast.light_at(q, t)[0]
		fast = maxf(fast, p.distance_to(was) * 2.0)
		was = p
		var d := p.distance_to(Feast.light_at(near, t)[0])
		apart = [minf(apart[0], d), maxf(apart[1], d)]
	ok(fast < 1.0, "with the breeze, too, it drifts: %.2f m a second at most" % fast)
	ok(apart[0] < 0.75 and apart[1] > 0.85 and apart[1] < 2.0, "two beside each other come closer and part, but stay together: %.2f to %.2f m" % apart)
	ok(Feast.light_at(q, 640.0) == Feast.light_at(q.duplicate(true), 640.0), "and that, too, hangs on the clock alone")
	var P := {"lights": [q, {"far": 5.0, "seed": 0.9, "out": 600.0}, {"far": 20.0, "seed": 0.1, "out": 600.0}]}
	Feast._last_one(P)
	ok(absf(float(q.out) - Feast.bell() - float(Feast.cfg.times.last)) < 0.01 and float(P.lights[1].out) == 600.0, "one that is far out burns longest")
	ok(Feast.bell() + float(Feast.cfg.times.last) < float(Coin.cfg.rent.every_seconds) and float(Feast.cfg.times.last) > float(Feast.cfg.times.burnt[1]), "until just before dawn, after all the others")
	ok(Feast._in_a_hull([[Vector2(0, 0), Vector2(0, 1), 3.0, 1.0]], Vector2(1.3, 2.0), 0.45) and not Feast._in_a_hull([[Vector2(0, 0), Vector2(0, 1), 3.0, 1.0]], Vector2(1.6, 0.0), 0.45), "none drifts into a boat that lies there")


## What they do while they stand there (FEAST2): four beside each other at a quay's edge, one of them a child that sets a light.
func life() -> void:
	var folk := []
	for i in 4:
		folk.append({"at": Vector2(i * 0.8, 0.0), "y": 1.0, "out": Vector2(0, 1), "edge": 0.6, "gap": 0.6, "quay": true, "face": Vector2(0, 1), "kind": "man", "child": i == 1, "tall": 0.7 if i == 1 else 1.0, "behind": 0.0, "lamp": i == 3})
	var bell := Feast.bell()
	var q := {"t": bell + 40.0, "who": [0, 1], "from": Vector2(0.8, 1.0), "dir": Vector2(0, 1), "far": 20.0, "slows": 30.0, "sway": 0.0, "phase": 0.0, "out": bell + 150.0, "seed": 0.5}
	folk[1]["sets"] = {"t": q.t, "ahead": 0.2, "y": 1.0}
	var P := {"groups": [{"folk": folk, "t0": bell, "t1": bell + 95.0, "way": {"len": 14.0}}], "lights": [q], "lines": [], "taken": PackedVector2Array(folk.map(func(F): return F.at))}
	FeastLife.plan(FakeQuay.new(), P)
	ok(folk.all(func(F): return F.has("acts") and int(F.eyes) == 0), "everybody has something to look at")
	var h := FeastLife.how(folk[1], float(q.t), Vector2.INF)
	ok(h.to == "stoop" and h.on == 1.0 and absf(h.ahead - 0.2) < 0.001, "the hand lets go when they are down at the water: %s" % h)
	h = FeastLife.how(folk[1], float(q.t) - 5.0, Vector2.INF)
	ok(h.from == "stand" and h.ahead == 0.0 and absf(h.on) < 0.95, "before that they stand at their place: %s" % h)
	for F in folk:
		var last := -INF
		for a in F.acts:
			ok(float(a.a) >= last and float(a.b) > float(a.a), "one thing after the other: %s" % [F.acts])
			last = a.b
			ok(not F.has("sets") or float(a.b) < float(q.t) - FeastLife.before(0.2) or float(a.a) > FeastLife.done_at(folk[1].sets), "nobody is spoken to while they set a light")
	h = FeastLife.how({"at": Vector2.ZERO, "y": 0.0, "out": Vector2(0, 1), "face": Vector2(0, 1), "lamp": false, "acts": []}, bell, Vector2(20, 20))
	ok(h.to == "left" and h.on > 0.8, "a light out to the left: the head turns left: %s" % h)   # (+x is the left of somebody who looks along +z)
	h = FeastLife.how({"at": Vector2.ZERO, "y": 0.0, "out": Vector2(0, 1), "face": Vector2(0, 1), "lamp": true, "acts": []}, bell, Vector2(-5, 20))
	ok(h.to == "lamp_right" and h.on < 0.5, "to the right, a little, with the lantern in the hand: %s" % h)
	var E: Dictionary = (load(FeastFolk.RES) as Resource).get_meta("evening")
	for k in ["stand", "left", "right", "down", "point", "stoop_1", "stoop_2", "stoop", "sit_1", "sit_2", "sit_3", "sit", "sit_left", "sit_right", "sit_low", "rest_1", "rest_2", "rest_3", "rest", "rest_left", "rest_right", "clasp", "clasp_left", "clasp_right", "lamp", "lamp_left", "lamp_right"]:
		ok((E["keys"] as PackedStringArray).has(k), "there is a posture for it: " + k)
	var W: Dictionary = (load("res://kit/people/people.res") as Resource).get_meta("people")
	for kind in ["man", "woman"]:                              # (the postures belong to these very figures: whoever makes people.res anew makes evening.res anew)
		for level in ["frames", "far"]:
			var v: PackedVector3Array = ((W[kind][level] as Array)[-1] as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var img: Image = E[kind][level][0]
			var off := 0.0
			for i in range(0, v.size(), 37):
				var c := img.get_pixel(i % 128, i / 128)
				off = maxf(off, Vector3(c.r, c.g, c.b).distance_to(v[i]))
			ok(off < 0.003 and img.get_height() == int(E[kind][level][2]) * (E["keys"] as PackedStringArray).size(), "%s %s: standing is standing as in people.res: %.4f" % [kind, level, off])


class FakeQuay:
	func walk_y(_p) -> float:
		return 1.0


func lanterns() -> void:
	var P := {"lines": [], "ropes": []}
	var n := Feast._hang(P, Vector3(0, 5, 0), Vector3(7, 5.5, 0), Feast.cfg.lines)
	ok(n == int(7.0 / float(Feast.cfg.lines.every_m)) and P.lines.size() == n and P.ropes.size() == 1, "a line with its lanterns: %d" % n)
	ok(P.lines.all(func(q): return q.at.y < 5.6 and q.at.y > 4.5 and q.at.x > 0.0 and q.at.x < 7.0), "they hang on it")
	var q := {"t": 530.0, "out": 655.0}
	ok(Feast.lit(q, 529.0) == 0.0 and Feast.lit(q, 540.0) == 1.0 and Feast.lit(q, 657.0) == 0.0, "lit in the evening, put out at night")


func _facts(day: int, feast: Dictionary) -> Dictionary:
	return {"day": day, "name": "Porto", "at": Vector2(5, 5), "families": 9, "homes": {"a": 9}, "plots": {"a": true}, "stands": {"a": true}, "spots": {"a": Vector2.ZERO}, "floors": {"a": 2},
		"name_of": func(_i, _f): return "Rossi", "total": 9, "arrived": 9, "from": "", "moved": 0, "things": [], "made": {}, "want": {}, "purse": 50, "boat": {}, "ship": {}, "towns": [], "isle": "Capraia",
		"goods_known": {}, "came": {}, "year": func(): return {"boats": 3, "best": ""}, "feast": feast}


func book() -> void:
	# what the game saw of that evening
	Feast.known = {2: {"day": 23, "from": Feast.first_light(), "rest": true}}
	ok(Feast.for_book(2, 23) == {"rest": true}, "the evening was, and nobody worked")
	ok(Feast.for_book(2, 24).is_empty() and Feast.for_book(1, 23).is_empty(), "not in another week, nor in another town")
	Feast.known[2].rest = false
	ok(Feast.for_book(2, 23) == {"rest": false}, "somebody was still carrying")
	Feast.known[2] = {"day": 23, "from": Feast.first_light() + 40.0, "rest": true}
	ok(Feast.for_book(2, 23) == {"rest": false}, "looked at only from later on: that is not certain")
	Feast.known[2].day = 24
	ok(Feast.for_book(2, 24).is_empty(), "an evening to look at it is not written down")
	Feast.forget()
	# somebody of the town carries something at nine in the evening
	LiveFish.towns = {0: {"loads": [{"arrive": 21.0}]}}
	Records.today = 23
	Feast.watch(0, 20.0)
	ok(not Feast.known[0].rest, "whoever still carries something is seen")
	LiveFish.towns = {0: {"loads": [{"arrive": 19.0}]}}
	Feast.forget()
	Feast.watch(0, 20.0)
	ok(Feast.known[0].rest, "and a load that is there already is none")
	Feast.forget()
	LiveFish.towns = {}
	# and what the book makes of it
	TownBook.reset()
	var said := {}
	for day in range(1, 16 * 9):
		var E := {"rest": day != 7} if Feast.is_week(day) else {}
		for e in TownBook.look(0, _facts(day + 1, E)):
			if str(e.kind) == "feast":
				said[day] = str(e.text)
	ok(said.get(7, "") == "In the evening lights were set on the water.", "the first time, in plain words; that nobody worked is not said, for it was not so: %s" % [said])
	ok(said.keys() == [7, 55, 103], "and not again before three years are over: %s" % [said.keys()])
	ok(str(said.get(55, "")).ends_with("Nobody worked.") and str(said.get(55, "")) != str(said.get(103, "")), "that nobody worked is said when it is so: %s" % [said])
	TownBook.reset()
	var none := []
	for day in range(1, 40):
		none.append_array(TownBook.look(0, _facts(day + 1, {})).filter(func(e): return str(e.kind) == "feast"))
	ok(none.is_empty(), "no evening, no line")
	TownBook.from_save({"books": {0: {"entries": []}}, "came": {}}, [0])
	ok(int(TownBook.books[0].feast) == -1, "a book of before knows of none")
	TownBook.reset()
