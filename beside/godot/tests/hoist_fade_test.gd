extends SceneTree
## 26 Dec 2026 (Adam, of the leudo at its berth: "boat should rock a little less when berthed, when men appear on deck they should fade in"): whoever of the crew comes or goes fades, whoever goes on does not,
## nothing of him stays behind, and a big boat that is tied up moves less than a gozzo does.
## godot --headless --path godot -s tests/hoist_fade_test.gd

var _n := 0
var _bad := 0


func ok(good: bool, what: String) -> void:
	_n += 1
	if not good:
		_bad += 1
		print("FAIL ", what)


class TestPier:
	var _seen := 1
	func look() -> void:
		pass
	func _on_deck(p: Vector2) -> bool:
		return p.x > 3.95 and p.x < 6.35 and absf(p.y) < 14.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	PropKit.ready()
	Coin.ready()
	Trades.ready()
	Hoist.ready()
	Berthing.ready()
	HoistShow.all = true
	for id in ["leudo", "tartana"]:
		await _crew(id)
	_rocks()
	print("Hoist fade tests: %d checks, %d failed" % [_n, _bad])
	quit(1 if _bad else 0)


## How much of each man is there: one number for each of the three (who is drawn twice counts twice).
func _much(s: HoistShow) -> Array:
	var out := [0.0, 0.0, 0.0]
	for e in [[s.helm, 0], [s.guide, 0], [s.hand, 1], [s.mate, 2], [s.sitter, 2]]:
		if e[0] != null and e[0].visible:
			var v = e[0].get_instance_shader_parameter(&"seen")
			out[e[1]] += 1.0 if v == null else float(v)
	for c in HoistShow.crews:
		out[int(c.get("which", 0))] += float(c.get("seen", 1.0))
	return out


func _crew(id: String) -> void:
	var w := Node3D.new()
	root.add_child(w)
	var b := PropKit.add(w, id, Vector3.ZERO, 0.0, "Afloat")
	var s := HoistShow.of(b, "bench")
	if id == "leudo":
		s.stow("off", {"wine": 20, "salt": 20})
	while not HoistShow._read():
		await process_frame
	var pier = TestPier.new() if id == "leudo" else null
	var step := 1.0 / 30.0
	# the morning: at first nobody is on deck, then they come up one after another, work, and at night they go below. No man goes from nothing to all of him in one frame
	var most := 0.0
	var part := 0
	var top := 0.0
	var was: Array = []
	var bed := 60.0
	for i in 2400:
		var t := i * step - 1.0
		SailingBoat.clock += step
		s.berth(Transform3D.IDENTITY, maxf(t, 0.0) if t >= 0.0 else -1.0, 63.0, 1.0, true, [], Vector3.ZERO, pier, false, {"opens": 9.45, "up": t, "down": t - bed})
		var now := _much(s)
		if not was.is_empty():
			for k in 3:
				most = maxf(most, absf(now[k] - was[k]))
				top = maxf(top, now[k])
				part += int(now[k] > 0.02 and now[k] < 0.98)
		if now[0] < 0.5 and s._rig.has("line"):
			ok(not s._rig.line.visible, "%s: no hand line without the man who holds it, %.2f s" % [id, t])
		was = now
		HoistShow.crews.clear()
	print("%s: from one frame to the next at most %.2f of a man comes or goes; in part there in %d frames; at most %.2f of each" % [id, most, part, top])
	ok(most < 0.3, "%s: nobody comes or goes at once" % id)
	ok(part > 10, "%s: some are seen coming" % id)
	ok(top <= 1.01, "%s: nobody is drawn twice" % id)
	# a very fast game: all go below in one frame; they still fade
	s.berth(Transform3D.IDENTITY, 5.0, 63.0, 20.0, true, [], Vector3.ZERO, pier, true, {})
	for i in 30:
		SailingBoat.clock += step
		s.berth(Transform3D.IDENTITY, 5.0, 63.0, 20.0, true, [], Vector3.ZERO, pier, true, {})
		was = _much(s)
		HoistShow.crews.clear()
	ok(was[0] + was[1] > 1.9, "%s: they are all there" % id)
	SailingBoat.clock += step
	s.berth(Transform3D.IDENTITY, 5.1, 63.0, 20.0, true, [], Vector3.ZERO, pier, true, {"down": 100.0})
	var now := _much(s)
	ok(now[0] > 0.6 and now[0] < 1.0 and now[1] > 0.6 and now[1] < 1.0, "%s: a frame after they were sent away they are still partly there: %s" % [id, now])
	ok(s.men() == 0, "%s: but nobody counts as aboard" % id)
	var then := now.duplicate()                               # a pause: they stay as they are
	s.berth(Transform3D.IDENTITY, 5.1, 63.0, 20.0, true, [], Vector3.ZERO, pier, true, {"down": 100.0})
	ok(_much(s) == then, "%s: in a pause nobody fades on" % id)
	for i in 15:
		SailingBoat.clock += step
		s.berth(Transform3D.IDENTITY, 5.2, 63.0, 20.0, true, [], Vector3.ZERO, pier, true, {"down": 100.0})
	ok(_much(s) == [0.0, 0.0, 0.0], "%s: and then they are gone" % id)
	# out of the picture and back: they were there all along
	SailingBoat.clock += 5.0
	s.berth(Transform3D.IDENTITY, 5.3, 63.0, 20.0, true, [], Vector3.ZERO, pier, true, {})
	ok(_much(s)[1] == 1.0, "%s: seen again after a while they are simply there" % id)
	w.free()


func _rocks() -> void:
	var water: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/water.json"))
	var sea := Sea.new()
	root.add_child(sea)
	sea.cfg = water.rolling if water.has("rolling") else water
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	sea.mat = mat
	sea.set_process(false)
	sea.waves = [[Vector2(0, 1), TAU / 40.0, 0.4, 0.0, TAU / 6.8, 0.0, 40.0], [Vector2(0.8, 0.6), TAU / 17.0, 0.2, 0.0, TAU / 4.1, 1.0, 17.0]]
	var two := []
	for big in [false, true]:                                  # the same hull, once as any boat and once as a tartana or leudo
		var b := Node3D.new()
		root.add_child(b)
		b.position = Vector3(0, 0, 90)
		b.set_meta(&"lies", true)
		if big:
			b.set_meta(&"big_boat", "leudo")
		sea.add_float(b, 5.9, 2.2)
		two.append([b, 0.0, 0.0])
	for i in 1800:
		sea._clock += 1.0 / 30.0
		sea._process(0.0 if i == 0 else 1.0 / 30.0)
		for e in two:
			e[1] = maxf(e[1], rad_to_deg(e[0].basis.y.angle_to(Vector3.UP)))
			e[2] = maxf(e[2], absf(e[0].position.y))
	print("tied up in a high test sea: any boat leans %.2f degrees and goes up and down %.2f m, a big one %.2f and %.2f" % [two[0][1], two[0][2], two[1][1], two[1][2]])
	ok(two[1][1] < two[0][1] * 0.75 and two[1][1] > two[0][1] * 0.4, "a big boat leans less at its berth, but it is not dead still")
	ok(two[1][2] < two[0][2] * 0.75 and two[1][2] > two[0][2] * 0.4, "and goes up and down less")
