extends SceneTree
## ST2: the shapes of the stairs the player places: that their parts join, end on the ground, turn to the side they are called after, and are kept in a save. No town is needed.
##   godot --headless --path godot -s tests/stair_shape_test.gd
const Own := preload("res://scripts/own_stairs.gd")
const Shape := preload("res://scripts/stair_shape.gd")
var checks := 0
var failed := 0
var S := {"rise": 0.18, "tread": 0.32, "half": 0.9, "by": 1.0, "most": 26}


func ok(what: String, good: bool, more := "") -> void:
	checks += 1
	if not good:
		failed += 1
		print("  FAILED: %s %s" % [what, more])


## Level ground at 0, as StairsTool._down looks for the foot.
func down(top: Vector2, way: Vector2, y: float) -> Dictionary:
	var n := roundi(y / S.rise)
	if n < 1:
		return {"why": "flat"}
	return {"top": top, "way": way, "long": n * S.tread, "half": S.half, "y": y, "low": 0.0, "n": n}


func _init() -> void:
	Own.ready()
	for w in Shape.GO + Shape.WIDE + Shape.SIDES + Shape.STEEP + ["ramp_round", "ramp", "unused", "build", "bin"]:
		ok("a word for " + w, str(Shape.cfg().words.get(w, "")).length() > 3)
	for w in Shape.GO + Shape.WIDE + Shape.SIDES + Shape.STEEP:
		ok("a picture for " + w, FileAccess.file_exists("res://ui/stairs/%s.svg" % w))
	for k in ["hill", "bend", "deep"]:
		ok("a reason for " + k, Own.words(k).length() > 5)
	ok("left of somebody going south is east", (Vector2(0, 1).orthogonal() * Shape.hand("left")).is_equal_approx(Vector2(1, 0)))
	for out: Vector2 in [Vector2(0, 1), Vector2(0.6, -0.8)]:
		for wide: String in Shape.WIDE:
			S.half = 0.9 * float(Shape.cfg().wide[wide])
			for n in [2, 4, 7, 15, 20]:
				for go: String in Shape.GO.filter(func(g): return not Shape.Round.is_one(g)):
					_one(out, wide, n, go)
	S.half = 0.9
	_spirals()
	ok("no stairs on level ground", Shape.make(Vector2.ZERO, Vector2(0, 1), 0.0, "u_left", S, down, func(_p): return 0.0).has("why"))
	ok("nor through a hill beside them", str(Shape.make(Vector2.ZERO, Vector2(0, 1), 2.7, "left", S, down, func(p): return 3.0 if p.x > 1.0 else 0.0).get("why", "")) == "hill")
	ok("the price goes by the width", Own.stone_for(20, 0.75) < Own.stone_for(20) and Own.stone_for(20) < Own.stone_for(20, 1.8), "%d %d %d" % [Own.stone_for(20, 0.75), Own.stone_for(20), Own.stone_for(20, 1.8)])
	Own.reset()
	Own.add({"on": "pad", "at": Vector2(1.5, 2), "in": Vector2(0, 1), "stone": 3, "parts": {"0": 3}, "town": 0, "shape": {"go": "u_left", "wide": "grand", "sides": "rail", "steep": "gentle", "n1": 5}})
	Own.add({"on": "lane", "at": Vector2(9, 2), "in": Vector2(0, 1), "stone": 1, "parts": {}, "town": 0})
	Own.from_save(JSON.parse_string(JSON.stringify(Own.to_save())))
	var sh: Dictionary = Own.made[0].get("shape", {})
	ok("the shape is saved and loaded", sh.get("go") == "u_left" and sh.get("wide") == "grand" and sh.get("sides") == "rail" and sh.get("steep") == "gentle" and int(sh.get("n1", 0)) == 5, str(sh))
	ok("... and plain ones stay plain", not Own.made[1].has("shape"))
	ok("a shape from before the steepness has the usual one", Shape.full({"go": "left", "wide": "grand", "sides": "rail"}).steep == "usual")
	Own.reset()
	print("stair_shape_test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


func _grown(p: Dictionary) -> PackedVector2Array:
	return Own.strip((p.top as Vector2) - (p.way as Vector2) * 0.02, p.way, float(p.long) + 0.04, float(p.half) + 0.02)


func _one(out: Vector2, wide: String, n: int, go: String) -> void:
	var y := n * float(S.rise)
	var tag := "%s %s, %d steps" % [go, wide, n]
	var F := Shape.make(Vector2(3, 4), out, y, go, S, down, func(_p): return 0.0)
	if F.has("why"):
		ok(tag + " fits on open ground", y > float(Shape.cfg().over) or Shape.turns(go) and n < 4, str(F))
		return
	ok(tag + ": as many steps as the height needs", int(F.n) == n, str(F.n))
	var P: Array = F.parts
	ok(tag + ": the last step is on the ground", absf(float(P[-1].low)) < 0.02, str(P[-1].low))
	for i in range(1, P.size()):
		ok(tag + ": each part begins at the height the last one ends", absf(float(P[i].y) - float(P[i - 1].low)) < 0.01)
		ok(tag + ": and touches it", Own.meet(_grown(P[i - 1]), _grown(P[i])))
	for i in P.size():
		for j in i:
			ok(tag + ": no two parts lie in each other", not Own.meet(Shape.strip(P[i], -0.03), Shape.strip(P[j], -0.03)), "%d %d" % [j, i])
	var al := out.orthogonal() * Shape.hand(go)
	var foot: Array = Shape.foot(F)
	var want := out if go == "straight" else (al if not go.begins_with("u_") else -al)
	ok(tag + ": it goes on the way its name says", (foot[1] as Vector2).is_equal_approx(want), str(foot))
	for i in F.pts.size():
		var q: Vector2 = F.pts[i]
		ok(tag + ": people walk on the stairs", i == 0 or i == F.pts.size() - 1 or P.any(func(p): return Geometry2D.is_point_in_polygon(q, Shape.strip(p, 0.06))), str(q))
		if i > 0:
			ok(tag + ": and never jump", absf(float(F.ys[i]) - float(F.ys[i - 1])) < 0.5, "%s %s" % [F.ys[i - 1], F.ys[i]])
	for s in F.sides:
		ok(tag + ": a way out for each piece of a side", s.os.size() == s.pts.size() - 1)
		for i in s.os.size():
			var mid: Vector2 = ((s.pts[i][0] as Vector2) + (s.pts[i + 1][0] as Vector2)) * 0.5
			ok(tag + ": outside its sides there are no steps", not P.any(func(p): return Geometry2D.is_point_in_polygon(mid + (s.os[i] as Vector2) * 0.02, Shape.strip(p, -0.005))) or not s.free)


## ST3: round a post. For every steepness, width and height: does it fit on level ground, can one walk upright all the way, does everybody keep to his turn.
func _spirals() -> void:
	var Round = Shape.Round
	var land := func(_p): return 0.0
	for steep: String in Shape.STEEP:
		var st: Array = Shape.cfg().steep[steep]
		for wide: String in Shape.WIDE:
			var by := float(Shape.cfg().wide[wide])
			var T := {"rise": 0.18 * float(st[0]), "tread": 0.32 * float(st[1]), "half": 0.9 * by, "by": by, "wide": wide, "most": ceili(26 / float(st[0]) - 0.01)}
			var line := ""
			for n in range(3, int(T.most) + 1):
				for go: String in ["spiral_left", "spiral_right"]:
					var out := Vector2(0.6, 0.8)
					var y: float = n * T.rise
					var F := Shape.make(Vector2(3, 4), out, y, go, T, func(_a, _b, _c): return {}, land)
					var tag := "%s, %s, %s, %d steps" % [go, wide, steep, n]
					if go == "spiral_left":
						line += " %d:%s" % [n, str(F.why) if F.has("why") else "%.2f" % Round.turns(F.round)]
					if F.has("why"):
						ok(tag + " fits", steep != "usual" or wide != "normal" or n < int(Shape.cfg().round.least), str(F.why))
						continue
					var R: Dictionary = F.round
					ok(tag + ": as many steps as the height needs", int(R.n) == n and absf(float(F.low)) < 0.02)
					var a: Vector2 = (R.c as Vector2) + (R.al as Vector2)
					ok(tag + ": turns to the side it is called after", signf(Round.on(R, 0.0).cross(Round.on(R, 0.5))) == (1.0 if go == "spiral_right" else -1.0), str(a))
					ok(tag + ": the round keeps off the wall", ((R.c as Vector2) - Vector2(3, 4)).dot(out) > float(R.r1))
					var last := NAN
					var pts: Array = F.pts
					var worst := 0.0
					var head := INF
					var at_ := ""
					for i in range(1, pts.size()):
						for q in 6:
							var p := (pts[i - 1] as Vector2).lerp(pts[i], q / 6.0)
							var want := lerpf(F.ys[i - 1], F.ys[i], q / 6.0)
							var h: float = Round.height(R, p, last, land)
							if not is_nan(h):
								worst = maxf(worst, absf(h - want))
								last = h
								for u in Round.levels(R, p) + (PackedFloat32Array([float(R.y) + 0.05]) if Round.on_landing(R, p) else PackedFloat32Array()):
									if u > h + 0.7:
										if u - 0.05 - Round.thick(T.rise) - h < head:
											head = u - 0.05 - Round.thick(T.rise) - h
											at_ = "at %.2f of %.2f, %.2f under %.2f" % [i - 1 + q / 6.0, pts.size(), h, u]
					ok(tag + ": who walks down stays on his turn", worst < float(T.rise) * 1.6, "%.2f" % worst)
					ok(tag + ": and has room for his head", head > 1.7, "%.2f %s" % [head, at_])
					var back := Shape.make(Vector2(3, 4), out, y, go, T, func(_a, _b, _c): return {}, land, int(F.n1))
					ok(tag + ": the same again with what was kept", (back.round.c as Vector2).is_equal_approx(R.c) and is_equal_approx(back.round.da, R.da))
			print("  turns, %s, %s:%s" % [steep, wide, line])
