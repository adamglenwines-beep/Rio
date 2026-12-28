extends SceneTree
## KA9: how a placed building stands on a quay (scripts/on_quay.gd, data/on_quay.json), without a map: which kinds, how much paving each takes, where it may stand, and the way to its door.
##   godot --headless --path . -s tests/on_quay_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func _init() -> void:
	(func() -> void:
		_all()
		print("%d checks, %d failed" % [n, bad])
		quit(1 if bad else 0)).call_deferred()


func _all() -> void:
	Households.ready()
	OnQuay.ready()
	OpenGround.ready()
	Quay.ready()
	var S: Dictionary = Households.cfg.services
	for kind: String in OnQuay.cfg.own_ground:
		ok(S.has(kind), "%s, which keeps to its own ground, is in the game" % kind)
	var ui: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json"))
	var on := []
	for g in ui.build_groups:
		for kind in g.kinds:
			if OnQuay.knows(kind):
				on.append(kind)
	ok(on.size() >= 24, "all other buildings of the Build menu stand on a quay (%d)" % on.size())
	for kind in ["stall_legs", "slope_rule", "gap", "nothing"]:
		ok(not OnQuay.knows(kind), "%s is no building" % kind)
	# a plain quay, 40 m along the water (towards -z) and 16 m deep
	var poly := PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 16), Vector2(0, 16)])
	var strip := PackedVector2Array([Vector2(0, 0), Vector2(40, 0), Vector2(40, 2.2), Vector2(0, 2.2)])
	var steps := PackedVector2Array([Vector2(18, 13), Vector2(21, 13), Vector2(21, 16), Vector2(18, 16)])
	var K := {"poly": poly, "inner": Geometry2D.offset_polygon(poly, -0.4)[0], "some": {},
		"blocks": [[steps, Quay.box_of(steps), "steps", "way"], [strip, Quay.box_of(strip), "water", "water"]]}
	for kind in on:
		var R := OnQuay.room(kind)
		var hf := PlotField.svc_half(kind)
		ok(R[2] >= float(hf[0]) and -float(R[1]) >= float(hf[1]), "%s: its room is not smaller than itself" % kind)
		var half := Vector2(R[2] - R[0], R[3] - R[1]) * 0.5
		if half.y * 2.0 < 13.0:
			ok(OnQuay._why(K, kind, Vector2(9.0, 9.0), R, 0.0) == "", "%s: may stand in the middle of the paving (%s)" % [kind, OnQuay._why(K, kind, Vector2(9.0, 9.0), R, 0.0)])
		ok(OnQuay._why(K, kind, Vector2(19.5, 14.0), R, 0.0) != "", "%s: not on the steps" % kind)
		ok(OnQuay._why(K, kind, Vector2(30.0, 2.0), R, 0.0) != "", "%s: not at the water's edge" % kind)
		ok(OnQuay._why(K, kind, Vector2(39.0, 8.0), R, 0.0) != "", "%s: not half over the end" % kind)
		for yaw: float in [0.0, 0.7, PI]:
			var s := {"kind": kind, "at": Vector2(9, 9), "face": yaw}
			var D := OnQuay.door(s)
			var out := PlotField.door_dir(kind, yaw)
			ok(not Geometry2D.is_point_in_polygon(D[2], D[3]) and (D[1] - D[2]).normalized().dot(out) > 0.99 and (D[2] - s.at).normalized().dot(out) > 0.99, "%s: its door is outside it, on the side it looks to" % kind)
