extends SceneTree
## ST4: what stands on the player's stairs beside their shape: pots, a lamp, a shrine, an arch. That none of it is in anybody's way, that one walks upright under the arch, that all of it
## stands on something, and that it is kept in a save. No town is needed.
##   godot --headless --path godot -s tests/stair_dress_test.gd
const Own := preload("res://scripts/own_stairs.gd")
const Shape := preload("res://scripts/stair_shape.gd")
const X := preload("res://scripts/stair_extras.gd")
const Arch := preload("res://scripts/stair_arch.gd")
var checks := 0
var failed := 0
var S := {"rise": 0.18, "tread": 0.32, "half": 0.9, "wide": "normal", "by": 1.0, "most": 26}
var counts := {}


func ok(what: String, good: bool, more := "") -> void:
	checks += 1
	if not good:
		failed += 1
		print("  FAILED: %s %s" % [what, more])


func down(top: Vector2, way: Vector2, y: float) -> Dictionary:
	var n := roundi(y / S.rise)
	return {"why": "flat"} if n < 1 else {"top": top, "way": way, "long": n * S.tread, "half": S.half, "y": y, "low": 0.0, "n": n}


## The ground: level at 0, but the raised ground behind the edge.
func land(p: Vector2, F: Dictionary) -> float:
	return float(F.y) if (p - (F.top as Vector2)).dot(F.way) < -0.01 else 0.0


func _init() -> void:
	Own.ready()
	X.ready()
	for k in X.KINDS:
		ok("a word for " + k, str(Shape.cfg().words.get(k, "")).length() > 3)
		ok("a picture for " + k, FileAccess.file_exists("res://ui/stairs/%s.svg" % k))
	for k in ["no_room", "no_wall", "window"]:
		ok("a reason for " + k, Own.words(k).length() > 5)
	ok("on and off", X.put(X.put("", "arch", true), "pots", true) == "pots,arch" and X.put("pots,arch", "arch", false) == "pots" and X.has("pots,arch", "arch") and not X.has("pots", "arch"))
	ok("an arch costs stone, pots do not", X.stone({"with": "pots,arch"}) == X.stone({"with": "arch"}) and X.stone({"with": "arch"}) > 0 and X.stone({}) == 0)
	for wide: String in Shape.WIDE:
		for big: float in [0.9, 1.2]:
			S.half = big * float(Shape.cfg().wide[wide])
			S.wide = wide
			S.by = float(Shape.cfg().wide[wide])
			for n in [4, 7, 10, 13, 18]:
				for go: String in Shape.GO:
					for sides: String in Shape.SIDES:
						for steep: String in (Shape.STEEP if big < 1.0 else ["usual"]):      # (ST3: over steep and gentle steps too)
							S.rise = 0.18 * float(Shape.cfg().steep[steep][0])
							S.tread = 0.32 * float(Shape.cfg().steep[steep][1])
							_one(n, go, wide, sides, big, steep)
			S.rise = 0.18
			S.tread = 0.32
	print("what fits, of those tried: ", counts)
	S.half = 0.9
	for case_: Array in [[0.5, "", "house"], [0.0, "", "own"], [-0.3, "window", ""]]:      # a house beside the stairs: 0.5 m off with a blank wall, none, with a window 0.3 m off
		var F := Shape.make(Vector2(3, 4), Vector2(0, 1), 10 * float(S.rise), "straight", S, down, func(_p): return 0.0)
		F["shape"] = {"go": "straight", "wide": "normal", "sides": "wall"}
		var around := {"clash": func(_q, _e) -> String: return "", "house": func(_from, out: Vector2, _t, _top) -> float: return float(case_[0]) if out.x > 0.5 else 0.0}
		var no := X.settle(F, "arch", land.bind(F), around)
		ok("a house at %.1f: %s" % [case_[0], case_[1]], no.arch == case_[1], str(no))
		if case_[1] == "":
			var e: Dictionary = F.arch.ends.filter(func(q): return (F.arch.x as Vector2).x * float(q.sd) > 0.0)[0]
			ok("... its side there", e.kind == case_[2] and (e.kind != "house" or absf(float(e.x1) - float(e.edge) - 0.5) < 0.01), str(e))
	Own.reset()
	Own.add({"on": "terrace", "at": Vector2(1.5, 2), "in": Vector2(0, 1), "stone": 3, "parts": {"0": 3}, "town": 0, "shape": {"go": "left", "wide": "normal", "sides": "wall", "with": "pots,arch", "arch_at": "1:1.38:0.00:0.41"}})
	Own.add({"on": "pad", "at": Vector2(9, 2), "in": Vector2(0, 1), "stone": 3, "parts": {}, "town": 0, "shape": {"go": "l_left", "wide": "normal", "sides": "wall", "n1": 3}})
	Own.from_save(JSON.parse_string(JSON.stringify(Own.to_save())))
	var sh: Dictionary = Own.made[0].shape
	ok("saved and loaded", str(sh["with"]) == "pots,arch" and str(sh.arch_at) == "1:1.38:0.00:0.41" and str(Own.made[1].shape["with"]) == "" and int(Own.made[1].shape.n1) == 3, str(sh))
	Own.reset()
	print("stair_dress_test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed > 0 else 0)


func _one(n: int, go: String, wide: String, sides: String, big: float, steep := "usual") -> void:
	var y := n * float(S.rise)
	var F := Shape.make(Vector2(3, 4), Vector2(0, 1), y, go, S, down, func(_p): return 0.0)
	if F.has("why"):
		return
	var tag := "%s %s %s %s, %d steps, %.1f" % [go, wide, sides, steep, n, big]
	F["shape"] = {"go": go, "wide": wide, "sides": sides, "steep": steep}
	var L := land.bind(F)
	var no := X.settle(F, X.ALL, L)
	if Shape.Round.is_one(go):
		ok(tag + ": nothing stands on a spiral", X.KINDS.all(func(k): return no[k] == "no_room") and str(F.shape["with"]) == "")
	for k in X.KINDS:
		var c: Array = counts.get(k, [0, 0])
		counts[k] = [c[0] + (1 if no[k] == "" else 0), c[1] + 1]
		ok(tag + ": what does not fit says why", no[k] == "" or Own.words(no[k]).length() > 3, k)
		ok(tag + ": and is not there", (no[k] == "") == X.has(F.shape["with"], k), k)
	var again := X.settle(F, F.shape["with"], L)
	ok(tag + ": asked again it is the same", again.values().all(func(w): return w == ""), str(again))
	if not Shape.turns(go) and go == "straight":
		ok(tag + ": no shrine without a landing", no.shrine == "no_wall")
	var free := float(X.cfg.free)
	for k in ["shrine", "lamp", "pots"]:
		if not X.has(F.shape["with"], k):
			continue
		for q in X.places(F, k, L):
			var r := float(q.r) if k == "pots" else 0.0
			var d := X.off_way(F, q.p) - r
			var on_block: bool = k == "pots" and F.sides.any(func(s): return range(s.pts.size()).any(func(i): var B := X.block(F, s, i); return not B.is_empty() and (B[0] as Vector2).distance_to(q.p) < 0.01))
			ok(tag + ": %s leaves the way free" % k, d >= free - 0.02 or on_block or k == "lamp", "%.2f" % d)
			if k == "shrine":
				ok(tag + ": the shrine too, as deep as it is", X.off_way(F, (q.p as Vector2) + (q.o as Vector2) * float(X.cfg.shrine.out)) >= free - 0.02)
			if k == "lamp":
				ok(tag + ": a lamp hangs over heads", float(q.at.y) - float(F.low) > 1.9)
			if k == "pots" and not on_block:
				ok(tag + ": a pot stands on the stairs", F.parts.any(func(p): return Geometry2D.is_point_in_polygon(q.p, Shape.strip(p))))
			if F.has("arch"):
				ok(tag + ": %s does not stand in the arch" % k, k == "lamp" or not Arch.feet(F.arch, -0.02).any(func(f): return Geometry2D.is_point_in_polygon(q.p, f)))
	if not F.has("arch"):
		return
	var A: Dictionary = F.arch
	var line := []                                                 # one walks through it upright, on the way that people take, to each side of it
	for i in range(1, F.pts.size()):
		for u in 12:
			line.append([(F.pts[i - 1] as Vector2).lerp(F.pts[i], u / 12.0), lerpf(F.ys[i - 1], F.ys[i], u / 12.0)])
	var under := 0
	for q in line:
		var along := ((q[0] as Vector2) - (A.c as Vector2)).dot(A.way)
		var across := ((q[0] as Vector2) - (A.c as Vector2)).dot(A.x)
		if absf(along) > float(A.t) * 0.5 or absf(across) > float(A.R):
			continue
		under += 1
		for by: float in [-free, 0.0, free]:
			var up := (Arch.round_y(A, across + by * 0.6 + 0.16 * signf(by)) if absf(across + by) < float(A.R) else 0.0) - float(q[1]) - 0.05
			ok(tag + ": upright under the arch", up > 1.72, "%.2f at %.2f of %.2f" % [up, across + by, A.R])
	ok(tag + ": the arch is over the way", under > 0)
	for f in Arch.feet(A):
		ok(tag + ": its feet stand clear of the way", not line.any(func(q): return Geometry2D.is_point_in_polygon(q[0], f)))
		ok(tag + ": ... and beside every other part of the stairs", not F.parts.any(func(p): return (p.way as Vector2).dot(A.way) < 0.5 and go.begins_with("l_") and Own.meet(Shape.strip(p, -0.03), f)))
	for e in A.ends:
		ok(tag + ": each side is carried", e.kind == "wall" and float(F.y) + 0.05 >= float(A.ys) or float(e.bot) < float(A.y0) - 0.3, str(e))
	ok(tag + ": thick enough over the opening", float(A.yt) - float(A.yc) > 0.5)
	F.shape["arch_at"] = Arch.word(A)
	var G := F.duplicate(true)
	X.settle(G, F.shape["with"], L)
	ok(tag + ": from the save it stands at the same spot", (G.arch.c as Vector2).distance_to(A.c) < 0.02 and absf(float(G.arch.yt) - float(A.yt)) < 0.02)
