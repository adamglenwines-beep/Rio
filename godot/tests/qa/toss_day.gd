extends RefCounted
## T5 (29 Dec 2026): the man of a fishing gozzo who tosses his rope on to a bollard, in a saved town. The late save has no quay, so this lays one by the game's own rules near the fishing houses and
## gives their boats new berths. Then:
##   godot --headless --fixed-fps 30 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/toss_day.gd [--notoss] [--qaspeed=fast] [--midway] [--redraw] [--pause] [--quicker]
##     every trip home of a day looked at from what is drawn: one man and one rope at every moment, no jump of the boat, home at its second. --midway: the clock is put into the middle of each toss,
##     as after a load; --redraw: every boat is drawn again in the middle of one; --pause, --quicker: the game stops for a while, or runs faster, in the middle of one.
##   ... --looks=name:view:second,.. --out=DIR   pictures of the first boat, the seconds rising, or walkers of a later hour stand in the way (view: near, side, low, forty, usual, stone; second of the movement, 10 = lies tied) at --hour=11
##   ... --reel=view,from,to --out=DIR --fixed-fps 12   every frame from one second to another
const QA := preload("res://tests/qa/qa.gd")
const VIEWS := {"near": [Vector3(0.6, 1.2, 3.6), 118.0, 16.0, 7.5], "side": [Vector3(0, 1.0, 3.0), -100.0, 12.0, 8.5], "low": [Vector3(0, 1.2, 1.0), 105.0, 4.0, 16.0], "forty": [Vector3(0, 1.0, 2.0), 140.0, 30.0, 40.0],
	"usual": [Vector3(0, 1.0, 2.0), 150.0, 42.0, 120.0], "stone": [Vector3(0, 1.3, 4.9), 60.0, 24.0, 3.4], "film": [Vector3(0.4, 1.2, 2.2), 122.0, 18.0, 10.5], "over": [Vector3(0, 0.8, 2.6), 160.0, 55.0, 7.0],
	"rower": [Vector3(0, 0.8, 1.0), 122.0, 20.0, 4.5]}                       # (rower: goes with the boat, for the change from the oars to the rope)
var m
var f: PlotField
var day := 1.0
var was := {}
var by := {}
var gone := {}                                                # boats whose walkers of the hour before the clock was turned have left the list
var n := 0
var lines := []


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	Growth.speed = "slow"
	day = FishingDay.day_s()
	if QA.has("loaded"):                                     # (a game saved in the middle of a toss, --keep=<second>: what is seen from its first frame on)
		await _loaded()
		m.get_tree().quit()
		return
	await _lay()
	var mine := _boats()
	if QA.arg("keep") != "":
		await _keep(mine[0], float(QA.arg("keep")))
		m.get_tree().quit()
		return
	if QA.has("tell"):                                       # (where every fishing boat lies)
		for b in f.boats_node.get_children():
			var sp: Dictionary = f.moorings().spot(BoatWays.key_of(b))
			print("Toss day: %s sails %s crew %s: %s on %s at %s" % [BoatWays.key_of(b), b.get_meta("sails", "-"), b.has_meta("crew"), sp.get("how"), str(sp.get("id")), sp.get("at")])
		var M = f.moorings()
		for x in M.boats():
			for h in M.hosts():
				if str(x.kind) == "gozzo" and str(h.id).begins_with("quay"):
					print("Toss day: ", x.key, " town ", x.town, " from ", x.from, " drop ", x.drop, " reach ", x.reach, " ramp ", x.ramp, " -> ", (h.line.at as Vector2).distance_to(x.from), " deck ", HarbourMaster._on_deck(x, h, M.world(), []).keys(), " taken ", HarbourMaster._on_deck(x, h, M.world(), M.spots.values()).keys())
		for h in f.moorings().hosts():
			print("Toss day: host ", h.id, " ", h.town, " ", h.line.at)
		print("Toss day: kinds ", f.services.map(func(q): return "%s %s" % [q.kind, (q.at as Vector2).round()]).filter(func(q): return not q.begins_with("piazza")).slice(0, 40))
	print("Toss day: %d fishing gozzi have a berth at a quay with a bollard in reach" % mine.size())
	if QA.arg("looks") != "" or QA.arg("reel") != "":
		await _pictures(mine)
		m.get_tree().quit()
		return
	Growth.speed = QA.arg("qaspeed", "slow")
	var order := []
	for b: Node3D in mine:
		order.append([float(_hours(b).back_to), str(b.get_meta("place"))])
	order.sort()
	print("Toss day: a whole day")
	Coin.clock = day * 0.2
	was = {}
	gone = {}
	var frames := 0
	while Coin.clock < day * 0.98 and frames < 40000 and not QA.has("short"):
		await m.get_tree().process_frame
		frames += 1
		for b: Node3D in _boats():
			_look(b)
		if fposmod(Coin.clock, day) > day * 0.97:
			break
	_tell("the whole day")
	for o in order:
		await _home(str(o[1]), float(o[0]))
	_tell("each trip home by itself%s" % "".join(["midway", "redraw", "pause", "quicker"].filter(func(q): return QA.has(q)).map(func(q): return ", " + q)))
	m.get_tree().quit()


## Saves the game in the middle of the first boat's toss, for a second run with --qasave=t5mid --loaded.
func _keep(b: Node3D, at: float) -> void:
	var back := float(_hours(b).back_to) * day
	var key := str(b.get_meta("place"))
	Coin.clock = back - 60.0
	while Coin.clock < back - float(RopeToss.cfg.clip.end) + at:
		await m.get_tree().process_frame
	b = _boats().filter(func(q): return str(q.get_meta("place")) == key)[0]
	print("Toss day: saved at %.2f of %s, second %.2f of the toss, tossing %s: %s" % [Coin.clock, key, (b.get_meta("toss") as TossShow).c, b.get_meta("crew").tosser != null and b.get_meta("crew").tosser.visible, SaveGame.save(f, "t5mid")])


func _loaded() -> void:
	print("Toss day: loaded at %.2f; boats with a stone: %d" % [Coin.clock, _boats().size()])
	var to := Coin.clock + 20.0
	var said := {}
	while Coin.clock < to:
		await m.get_tree().process_frame
		for b: Node3D in _boats():
			_look(b)
			var W: Dictionary = was[str(b.get_meta("place"))]
			var now := "tossing %s, home %s" % [W.tosser, W.home]
			if said.get(b.name, "") != now:
				print("Toss day: %.2f %s: %s" % [Coin.clock, b.get_meta("place"), now])
				said[b.name] = now
	_tell("after a load in the middle")


func _tell(what: String) -> void:
	print("Toss day, %s:" % what)
	for k in by:
		print("Toss day: %s: %s" % [k, str(by[k])])
	for l in lines.slice(0, 40):
		print("Toss day FAULT: ", l)
	print("Toss day, %s: %d faults" % [what, n])
	n = 0
	lines = []
	by = {}


func _boats() -> Array:
	return f.boats_node.get_children().filter(func(b): return not b.is_queued_for_deletion() and b.has_meta("crew") and bool(b.get_meta("sails", false)) and _stone(b) != Vector2.INF)


func _stone(b: Node3D) -> Vector2:
	var sp: Dictionary = f.moorings().spot(BoatWays.key_of(b))
	if sp.get("how", "") != "deck" or not str(sp.id.host).begins_with("quay"):
		return Vector2.INF
	return f.quays().bollard_near((sp.foot as Vector2) + (sp.tie[0][1] as Vector2), float(Quay.cfg.berths.rope))


func _hours(b: Node3D) -> Dictionary:
	return f.boat_hours(b, f.fish_hours())


## The last seconds of one boat's trip home.
func _home(key: String, back: float) -> void:
	was = {}
	gone = {}
	Coin.clock = back * day - (5.0 if QA.has("midway") else 40.0)
	var did := false
	var from := Time.get_ticks_msec()
	for i in 4000:
		await m.get_tree().process_frame
		var b: Node3D = null
		for x: Node3D in _boats():
			if str(x.get_meta("place")) == key:
				b = x
			_look(x)
		if b == null:
			continue
		var c := float(RopeToss.cfg.clip.end) - (back * day - Coin.clock) if not RopeToss.cfg.is_empty() else 0.0
		if not did and c > 5.4 and c < 9.0:
			did = true
			if QA.has("redraw"):
				f._boats_sig = ""
				f.refresh(false)
			if QA.has("quicker"):
				Growth.speed = "fast"
			if QA.has("pause"):
				Growth.speed = "paused"
				for k in 30:
					await m.get_tree().process_frame
					for x: Node3D in _boats():
						_look(x)
				Growth.speed = QA.arg("qaspeed", "slow")
		if c > 14.0 or Time.get_ticks_msec() - from > 120000:
			break
	Growth.speed = QA.arg("qaspeed", "slow")


func _bad(k: String, what: String) -> void:
	n += 1
	lines.append("%.2f s of the day, %s: %s" % [Coin.clock, k, what])


func _look(b: Node3D) -> void:
	var k := str(b.get_meta("place"))
	var crew: GozzoNew = b.get_meta("crew")
	var S := _hours(b)
	var ends := (float(S.back_to) + float(S.get("rests", 0.0))) * day   # (Y2: a boat without a toss lies there for a while with its crew aboard)
	var e: Dictionary = by.get_or_add(k, {"stone": _own(b, _stone(b)), "home s": snappedf(ends, 0.01), "tosses": 0, "seconds of it": 0.0, "biggest step": 0.0, "its speed at the end": 0.0})
	var W: Dictionary = was.get(k, {})
	var tosser: bool = "tosser" in crew and crew.tosser != null and crew.tosser.visible
	var sits: bool = crew.man.visible or crew.net != null and (crew.net.man.visible or crew.net.oars.visible)
	var line: Node3D = b.get_node_or_null("MooringLine")
	var thrown: Node3D = b.get_node_or_null("TossRope")
	var home: bool = line != null and line.visible and not (Coin.clock >= float(S.back_to) * day and Coin.clock < ends)
	var on_foot: bool = f.movers.guests.any(func(g): return g.has("crew") and g.crew == str(b.get_meta("house", "")) and g.kind == "people")
	if not on_foot:
		gone[k] = true
	on_foot = on_foot and gone.has(k)                        # (after the clock is turned back the walkers of the later hour stay listed for a while, with --notoss just the same)
	var tied := int(home) + int(thrown != null and thrown.visible)
	if int(tosser) + int(sits) + int(on_foot and W.get("foot", false)) > 1:
		_bad(k, "the man is drawn more than once: tossing %s, in the boat %s, on foot %s" % [tosser, sits, on_foot])
	var turning := absf(Coin.clock - ends) < 0.02              # (the very second it is home: game and check may round it differently)
	if not turning and not home and int(tosser) + int(sits) == 0:
		_bad(k, "nobody is in the boat while it is out")
	if not turning and home and (tosser or sits):
		_bad(k, "he is still in the boat although it is home")
	if tied > 1:
		_bad(k, "two ropes are drawn")
	var at := Vector2(b.position.x, b.position.z)
	var now := Coin.clock
	if W.has("at"):
		var dt := now - float(W.now)
		if dt > 0.0 and dt < 1.0:
			var step: float = at.distance_to(W.at)
			if tosser or bool(W.tosser):
				e["biggest step"] = maxf(e["biggest step"], snappedf(step, 0.001))
				e["seconds of it"] = snappedf(float(e["seconds of it"]) + dt, 0.01)
			if step > 3.0 * dt + 0.06:
				_bad(k, "the boat jumps %.2f m in %.3f s" % [step, dt])
			if home and not bool(W.home):
				e["home at"] = snappedf(now, 0.01)
				if bool(W.tosser):
					e["step of the boat as it is home"] = snappedf(step, 0.001)
				var off := ends + StepAshore.waits(ends)               # Y8: he stays aboard until the rules look and send the fish off
				if absf(now - off) > dt + 0.02 and now > off:
					_bad(k, "home at %.2f and not at %.2f" % [now, off])
	if tosser and not W.get("tosser", false):
		e.tosses += 1
		e["he gets up at second"] = snappedf((b.get_meta("toss") as TossShow).c, 0.01)
		e["oars still out as he got up"] = snappedf(float(W.get("out", -1.0)), 0.01)
	if tosser and at.distance_to(b.get_meta("home")) > 6.0:
		_bad(k, "he tosses %.1f m from home" % at.distance_to(b.get_meta("home")))
	was[k] = {"at": at, "now": now, "tosser": tosser, "home": home, "out": crew.rowing.out, "foot": on_foot}


func _own(b: Node3D, p: Vector2) -> String:
	var sp: Dictionary = f.moorings().spot(BoatWays.key_of(b))
	var d := p - (sp.at as Vector2)
	return "%.2f m to its left, %.2f m ahead" % [d.dot(Vector2(cos(sp.yaw), -sin(sp.yaw))), d.dot(Vector2(sin(sp.yaw), cos(sp.yaw)))]


## A quay near the fishing houses, by the game's own rules, and new berths for their boats.
func _lay() -> void:
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		for g in ["stone", "wood", "lime"]:
			Towns.book(tid).stock[g] = 999
	var best := {}
	var many := 0.0
	Routes.list.clear()                                         # tartane and leudi choose their berths first, and gozzi make room for them: here none call
	var fishers: Array = f.plots.houses.filter(func(q): return q.kind != "annex" and f.trade.get("boats", {}).has(f.house_id(q)) and (q.m as Vector2).x > 300.0)       # (the second town has three gozzi and no big fishing boat)
	var M = f.moorings()
	var gozzo := {}
	M._solids = M._solid_things()
	var W: Dictionary = M.world()
	for x in M.boats():
		if str(x.kind) == "gozzo" and (x.key as String).begins_with("fish"):
			gozzo = x
	for h in fishers:
		var at = f.shore_point(h.m)
		if at == null:
			continue
		var near := fishers.filter(func(q): return (q.m as Vector2).distance_to(at) < 45.0).size()
		var up := Vector2(PlotField.height(at.x + 4, at.y) - PlotField.height(at.x - 4, at.y), PlotField.height(at.x, at.y + 4) - PlotField.height(at.x, at.y - 4)).normalized()
		for long in [24.0, 16.0]:
			for out in [4.0, 7.0, 10.0, 13.0]:
				for along in [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0, 50.0, -50.0]:
					var mid: Vector2 = at - up * out + up.orthogonal() * along
					var P: Dictionary = f.quays().look([mid - up.orthogonal() * long * 0.5, mid + up.orthogonal() * long * 0.5])
					if P.get("why", "?") != "" or float(P.len) < long * 0.8 or f.quays().check(P, true) != "":
						continue
					var room := 0
					for H in f.quays().hosts({"kind": "quay", "at": mid, "pts": P.pts, "turns": P.turns, "poly": P.poly, "town": 1}):
						for k in 11:
							for sd in H.sides:
								if not HarbourMaster._deck_place(gozzo, H, float(sd), float(H.line.get("keep", 1.8)) + k * 3.0, W, []).is_empty():
									room += 1
					if room * 10.0 + near > many:
						many = room * 10.0 + near
						best = P
	if best.is_empty():
		print("Toss day: no room for a quay")
		return
	print("Toss day: a quay of %.0f m at %s: '%s'" % [best.len, str(best.pts), f.quays().build(best)])
	for x in f.services.filter(func(q): return str(q.kind) in ["dock", "pier"]):       # (they would go on lying there)
		if (x.at as Vector2).distance_to(best.pts[0]) < 90.0:
			f.services.erase(x)
	for tid in Towns.ids():
		Towns.book(tid)["berths_for"] = ""
	M._sig = ""
	M._next = []
	f._boats_sig = ""
	f.refresh()
	for i in 60:
		await m.get_tree().process_frame
	LiveFish.towns.clear()
	f._live_sig = ""
	for i in 60:
		await m.get_tree().process_frame


## ---- pictures
func _pictures(mine: Array) -> void:
	if mine.is_empty():
		return
	QA.prep(m, float(QA.arg("hour", "11")))
	m.get_viewport().disable_3d = true
	var b: Node3D = mine[clampi(int(QA.arg("boat", "0")), 0, mine.size() - 1)]
	var key := str(b.get_meta("place"))
	print("Toss day: the boat of %s, its stone %s" % [key, _own(b, _stone(b))])
	var back := float(_hours(b).back_to) * day
	var end := float(RopeToss.cfg.clip.end) if not RopeToss.cfg.is_empty() else 9.45
	var F := QA.arg("reel").split(",")
	if F.size() == 3:
		_eye(b, F[0])
		Coin.clock = back - end + float(F[1]) - 6.0
		while Coin.clock < back - end + float(F[1]):
			await m.get_tree().process_frame
		m.get_viewport().disable_3d = false
		var i := 0
		while Coin.clock < back - end + float(F[2]):
			await m.get_tree().process_frame
			await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute(QA.arg("out"))
			m.get_viewport().get_texture().get_image().save_jpg("%s/%s_%04d.jpg" % [QA.arg("out"), F[0], i], 0.92)
			i += 1
			if i % 40 == 1:
				print("Toss day: picture %d at second %.3f" % [i, Coin.clock - back + end])
		print("Toss day: %d pictures" % i)
		return
	for s in QA.arg("looks").split(","):
		var p := s.split(":")
		var c := float(p[2])
		Growth.speed = "slow"
		Coin.clock = back - end + (c - 3.0 if s != QA.arg("looks").split(",")[0] else minf(c - 3.0, -1.0))      # (a clock that is put into the middle of a toss is no normal speed: he would not toss)
		while Coin.clock < back - end + c:
			await m.get_tree().process_frame
		Growth.speed = "paused"
		b = _boats().filter(func(q): return str(q.get_meta("place")) == key)[0]
		_eye(b, p[1])
		await m.get_tree().process_frame
		m.get_viewport().disable_3d = false
		await QA.snap(m, "%s/%s.png" % [QA.arg("out"), p[0]], 3)
		m.get_viewport().disable_3d = true


func _eye(b: Node3D, view: String) -> void:
	var sp: Dictionary = f.moorings().spot(BoatWays.key_of(b))
	var V: Array = VIEWS[view]
	var at := Transform3D(Basis(Vector3.UP, float(sp.yaw)), Vector3(sp.at.x, 0, sp.at.y)) * (V[0] as Vector3)
	if view == "stone":
		var q := _stone(b)
		at = Vector3(q.x, 1.6, q.y)
	elif view == "rower":
		at = b.global_transform * (V[0] as Vector3)
	QA.look(m, at, rad_to_deg(float(sp.yaw)) + float(V[1]) + float(QA.arg("turn", "0")), -float(V[2]), V[3])
