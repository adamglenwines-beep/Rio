extends "res://tests/qa/big_boats.gd"
## SHADOW1 (31 Dec 2026): one shadow for a boat, before (two) and after, at several places and hours. No save needed.
##   godot --path godot --rendering-method forward_plus ... -- --play --qa=res://tests/qa/boat_shadow.gd --out=/tmp/x [--only=sun,shade,...] [--ways=two,one] [--time]
## Hours are the sun's own (day_length.gd light). Cala, a gozzo in 2 m of water: sun 14.5, noon 12.5, morning 8, shade 16.5 (behind the hill). Open sea: deep (tartana and gozzo), sail (leudo under sail), low (18).
## --time: the same picture with and without, taking turns: milliseconds a frame (only true on a real graphics card).
const VIEWS := [
	["sun", "cala", 14.5, 20.0, -52.0, 80.0], ["noon", "cala", 12.5, 20.0, -52.0, 80.0], ["morning", "cala", 8.5, 24.0, -48.0, 80.0], ["shade", "cala", 16.5, 24.0, -48.0, 80.0],
	["deep", "sea", 15.0, 40.0, -45.0, 80.0], ["sail", "sail", 10.0, 48.0, -42.0, 60.0], ["evening", "sea", 17.5, 40.0, -42.0, 80.0],
	["mid", "mid", 13.5, 30.0, -50.0, 80.0], ["pier", "pier", 13.5, 34.0, -48.0, 80.0]]


func _put_boats(at: String) -> Vector2:
	_clear()
	if at == "cala":
		var c := Vector2(80, 70)
		_put("a", "gozzo", c, 60.0, "Afloat")
		return c
	if at == "mid":
		var c := Vector2(90, 74)
		_put("a", "gozzo", c, 60.0, "Afloat")
		_put("b", "tartana", c + Vector2(8, 7), 40.0, "Afloat")
		return c + Vector2(4, 3)
	if at == "pier":                                           # as the harbour master lays them, at the dock
		var c := Vector2.ZERO
		for id in ["tartana", "leudo"]:
			var sp: Dictionary = _spots.get("qa:" + id, {})
			if not sp.is_empty():
				_put(id, id, sp.at, rad_to_deg(float(sp.yaw)), "Afloat", {}, sp)
				c = sp.at
		return c
	if at == "sail":
		_put("a", "leudo", _sea, 40.0, "Sailing")
		return _sea
	_put("a", "gozzo", _sea + Vector2(-9, 6), 75.0, "Afloat")
	_put("b", "tartana", _sea + Vector2(4, -3), 75.0, "Afloat")
	return _sea


func _pictures(out: String) -> void:
	for v in VIEWS:
		if QA.arg("only") != "" and not v[0] in QA.arg("only").split(","):
			continue
		var c := _put_boats(v[1])
		await m.get_tree().process_frame
		m._set_time(DayLength.clock(v[2]))                     # (the hour of the sun: in winter it goes down earlier by the clock, WINTER1)
		QA.look(m, Vector3(c.x, 0, c.y), v[5], v[4], v[3])
		for way in QA.arg("ways", "two,one").split(","):
			m.valley_water.set_shader_parameter("boat_one", 0.0 if way == "two" else 1.0)
			if way.begins_with("cloud"):                       # a try: --ways=two,cloud0.7,cloud1
				m.valley_water.set_shader_parameter("boat_cloud", Vector3(float(way.trim_prefix("cloud")), 5.0, 11.0))
			await QA.snap(m, "%s/%s-%s.jpg" % [out, v[0], way], 4)
			print("QA boat shadow: %s %s, rigs %s" % [v[0], way, str(m.valley_water.get_shader_parameter("shadow_rig"))])
		if QA.has("time"):
			await _turns(v[0])


func _turns(what: String) -> void:
	var t := {0: [], 1: []}
	for turn in 6:
		m.valley_water.set_shader_parameter("boat_one", float(turn % 2))
		for i in 4:
			await m.get_tree().process_frame
		for i in 40:
			var t0 := Time.get_ticks_usec()
			await m.get_tree().process_frame
			t[turn % 2].append((Time.get_ticks_usec() - t0) / 1000.0)
	for k in t:
		t[k].sort()
	print("QA boat shadow time %s: two %.2f ms, one %.2f ms a frame (the middle one of 120)" % [what, t[0][60], t[1][60]])
