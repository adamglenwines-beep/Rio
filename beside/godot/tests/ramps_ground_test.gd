extends SceneTree
## R2 (plots, checks and cliffs run): a ramp from a piazza that ends on open ground, a lane or a path: the rule itself (scripts/ramp_ground.gd) on
## made-up land, what people and carts make of it, and what is kept in a save. No town is needed.
##   godot --headless --path godot -s tests/ramps_ground_test.gd

const RampGround := preload("res://scripts/ramp_ground.gd")
const Y := 2.05                          # how high the piazza's edge stands over the land at its foot, in most of these
var checks := 0
var failed := 0

func ok(what: String, good: bool, more := "") -> void:
	checks += 1
	if not good:
		failed += 1
		print("  FAILED: %s %s" % [what, more])

## A round piazza 8 m from its middle to its edge; its steps go down at (0, 8), towards +y.
func edge() -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 48:
		out.append(Vector2.from_angle(PI * 0.5 + TAU * k / 48.0) * 8.0)
	return out

func world(land: Callable, lanes := [], solid := [], walls := [], doors := []) -> Dictionary:
	return {"edge": edge(), "land": land, "raw": land, "solid": solid, "walls": walls, "doors": doors, "lanes": lanes, "old": Vector2(0, 12.0), "join": 3.5, "quays": []}

func lane(pts: Array, busy := {}) -> Dictionary:
	var out := PackedVector2Array()
	for i in range(1, pts.size()):
		var n := ceili((pts[i - 1] as Vector2).distance_to(pts[i]) / 0.5)
		for k in n:
			out.append((pts[i - 1] as Vector2).lerp(pts[i], float(k) / n))
	out.append(pts[-1])
	var b := []
	for i in out.size():
		b.append(str(busy.get(i, "")))
	return {"li": 0, "pts": out, "half": 1.5, "busy": b}

func box(x: float, z: float, half := 0.5) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x - half, z - half), Vector2(x + half, z - half), Vector2(x + half, z + half), Vector2(x - half, z + half)])

func find(W: Dictionary, how := {}) -> Dictionary:
	return RampGround.find([Vector2(0, 8), Vector2(0, 1), Y], W, how)

## What must hold for every one of them.
func sound(what: String, r: Dictionary, W: Dictionary) -> bool:
	ok(what + ": a ramp", r.has("o"), str(r.get("why", "")))
	if not r.has("o"):
		return false
	ok(what + ": never steeper than 1 in 4", float(r.grade) <= 0.2505, str(r.grade))
	ok(what + ": as wide as a cart needs", float(r.clear) >= 1.6 - 0.001)
	ok(what + ": level at its head", is_equal_approx(Ramps.surface(r, r.s0, 0.3), Y) and is_equal_approx(Ramps.surface(r, r.s1, 1.0), Y))
	for b: float in [0.0, 0.5, 1.0]:                              # its foot: no gap under it, no step up on to it, not under the earth
		var p := Ramps._line(r, r.s2) - (r.f as Vector2) * float(r.wide) * b
		var up := Ramps.surface(r, r.s2, float(r.wide) * b) - float(W.land.call(p))
		ok(what + ": its foot lies on the ground", up > -0.09 and up < 0.13, "%.2f at %.1f" % [up, b])
	var s := float(r.s0) + 0.05
	var out := 0.0
	while s < float(r.s2) - 0.3:
		for b: float in [0.1, float(r.wide) * 0.5, float(r.wide) - 0.1]:
			out = maxf(out, float(W.land.call(Ramps._line(r, s) - (r.f as Vector2) * b)) - Ramps.surface(r, s, b))
		s += 0.25
	ok(what + ": no earth on it", out <= 0.051, "%.2f" % out)
	var S := Ramps.shape(r)
	for e in W.solid + W.walls:
		ok(what + ": clear of what stands there", Geometry2D.intersect_polygons(S, e[0]).is_empty(), str(e[1]))
	for g in Geometry2D.intersect_polygons(S, edge()):
		var a := 0.0
		for i in g.size():
			a += (g[i - 1] as Vector2).cross(g[i]) * 0.5
		ok(what + ": it lies outside the piazza", absf(a) < 0.6, "%.2f m²" % absf(a))
	if not r.both:                                             # its landing reaches the piazza's edge, all along
		for k in 9:
			var u := lerpf(float(r.s0) + 0.05, float(r.s1) - 0.05, k / 8.0)
			var p := Ramps._line(r, u) - (r.f as Vector2) * Ramps.back_at(r, u)
			ok(what + ": no gap between its landing and the piazza", Quay.away(edge(), p) < 0.2, "%.2f" % Quay.away(edge(), p))
	var w := Ramps.way(r)
	for i in range(1, w[0].size() - 1):
		ok(what + ": the plots and the plants know its ground", Plots._inside(Array(Ramps.outer(r, 0.1)), w[0][i]), "%s" % [w[0][i]])   # (its bent back: see outer)
		ok(what + ": the way over it lies on it", absf(Ramps.y_at(r, w[0][i]) - float(w[1][i])) < 0.1, "%s" % [w[0][i]])
	return true

func _init() -> void:
	Ramps.ready()
	Households.ready()
	var wet: float = Ramps.cfg.open.wet
	Ramps.cfg.open["wet"] = -9.0                                # (most of these lands know no sea)
	Households.level_at = func(p: Vector2) -> float: return 2.0 if p.length() < 8.0 else 0.5
	var flat := func(_p: Vector2) -> float: return 0.5
	# level ground: straight on, 1 in 5
	var W := world(flat)
	var r := find(W)
	if sound("level ground", r, W):
		ok("level ground: straight on, 1 in 5, as wide as may be", int(r.turn) == 0 and absf(float(r.grade) - 0.2) < 0.001 and is_equal_approx(r.clear, 1.9), str(r))
		ok("level ground: it meets nothing yet, and the words say so", r.met.is_empty() and RampTool._alone(r) and str(Ramps.cfg.words.made_alone) == "The ramp is made. Carts will use it once a lane or path reaches its foot.")
	# the ground falls away in front, rises to one side: along the wall to that side, or as long as it takes
	for a: Array in [[0.0, 0.1], [0.1, 0.1], [0.1, 0.0], [-0.1, 0.05], [0.18, 0.02], [0.2, 0.2], [0.1, -0.2], [-0.05, -0.12]]:   # metres down for each metre: out, and to +x
		var land := func(p: Vector2) -> float: return 0.6 - (p.y - 8.0) * float(a[0]) - p.x * float(a[1])
		W = world(land)
		r = find(W)
		sound("ground falling %.2f out and %.2f aside" % a, r, W)
	var side := func(p: Vector2) -> float: return 0.6 - (p.y - 8.0) * 0.45 - p.x * 0.1   # too steep straight on
	W = world(side)
	r = find(W)
	if r.has("o"):
		sound("a steep shore", r, W)
		ok("a steep shore: along the wall, to the side that rises", int(r.turn) != 0 and (r.e as Vector2).x < 0.0, str(r.e))
	else:
		ok("a steep shore: in words", str(r.why).contains("No room for a ramp here"), str(r))
	r = find(world(func(p: Vector2) -> float: return 1.2 - (p.y - 8.0) * 0.8 - absf(p.x) * 0.9))
	ok("the land falls away all round: refused, and it says so", str(r.get("why")) == str(Ramps.cfg.words.no_fall), str(r))
	# only room for one steeper than 1 in 5
	W = world(flat, [], [[box(0, 19.2, 3.0), "building"], [box(9, 12, 5.0), "building"], [box(-9, 12, 5.0), "building"]])
	r = find(W)
	if sound("a short yard", r, W):
		ok("a short yard: steeper than 1 in 5, as gentle as fits", float(r.grade) > 0.2005 and float(r.grade) <= 0.2505, str(r.grade))
	W = world(flat, [], [], [[box(0, 14, 4.0), "building"], [box(9, 14, 4.8), "building"], [box(-9, 14, 4.8), "building"]])
	r = find(W)
	ok("houses all round: refused, and it says what is in the way", str(r.get("why", "")) == str(Ramps.cfg.words.no_thing) % str(Ramps.cfg.words.building), str(r.get("why")))
	Ramps.cfg.open["wet"] = wet
	W = world(func(p: Vector2) -> float: return 0.6 if p.y < 11.0 else -0.4)
	r = find(W)
	Ramps.cfg.open["wet"] = -9.0
	ok("the sea just in front: not into it", not r.has("o") or Ramps._line(r, r.s2).y < 11.6, str(r.get("why")))
	if r.has("o"):
		sound("the sea just in front", r, W)
	W = world(flat, [], [], [], [[Vector2(-6, 13), Vector2(6, 13)]])
	r = find(W)
	if sound("a door whose way out goes across", r, W):
		ok("a door whose way out goes across: it goes another way", not RampGround.crosses(Ramps.shape(r), Vector2(-6, 13), Vector2(6, 13)))
	# a lane at the foot of the steps: the ramp still meets it, at its foot
	for a: Array in [["straight on", [Vector2(0, 11.5), Vector2(0, 30)]], ["at a slant", [Vector2(0.2, 11.8), Vector2(-9, 15), Vector2(-20, 16)]], ["at a slant to the other side", [Vector2(0.2, 11.8), Vector2(9, 15), Vector2(20, 16)]], ["square across", [Vector2(-20, 13.0), Vector2(20, 13.0)]]]:
		W = world(flat, [lane(a[1])])
		r = find(W)
		if sound("a lane %s" % a[0], r, W):
			ok("a lane %s: it meets it, a cart goes on from there" % a[0], not r.met.is_empty() and r.met.cart and r.met.lanes == [0], str(r.met))
			ok("a lane %s: not through its side" % a[0], RampGround._lane(r, W.lanes[0], edge()) == "")
			ok("a lane %s: carts can use it, the words say" % a[0], not RampTool._alone(r))
			_walk("a lane %s" % a[0], r, W.lanes[0])
	var L := lane([Vector2(0, 11.5), Vector2(0, 30)], {4: "door", 9: "door", 14: "door"})
	W = world(flat, [L])
	r = find(W)
	ok("doors on that lane: it does not lie before them", not r.has("o") or not Array(L.pts).any(func(p): return L.busy[Array(L.pts).find(p)] != "" and Geometry2D.is_point_in_polygon(p, Ramps.shape(r))), str(r.get("why")))
	# what stands stays as it was made, whatever comes beside it; only another height or another edge of the piazza makes it be found anew
	W = world(flat)
	r = find(W)
	_stays("straight on", r, W)
	W = world(func(p: Vector2) -> float: return 0.5, [], [[box(0, 19.2, 6.0), "building"]])
	r = find(W)
	ok("no room straight on: along the wall", r.has("o") and int(r.turn) != 0, str(r.get("why")))
	_stays("along the wall", r, W)
	# raised, with something in the way on that side: another way on the same side or none, never to the other side
	W = world(flat, [], [[box(-14, 11, 4.0), "building"]] if (r.e as Vector2).x < 0.0 else [[box(14, 11, 4.0), "building"]])
	var r2 := RampGround.find([Vector2(0, 8), Vector2(0, 1), Y + 0.25], W, {"turn": r.turn, "slant": r.slant, "clear": r.clear})
	ok("raised, no room on that side: not to the other side of the steps", not r2.has("o") and str(r2.why).begins_with("No room") or r2.has("o") and int(r2.turn) == int(r.turn), str(r2.get("turn")))
	# a pit shut in between the ramp and the piazza's wall is paved over; ground that is open at its end stays open
	var bay := PackedVector2Array([Vector2(-8, -8), Vector2(9, -8), Vector2(9, 8), Vector2(5, 8), Vector2(3.5, 6.4), Vector2(2, 8), Vector2(-8, 8)])
	W = world(flat)
	W.edge = bay
	var F := RampGround._frame([Vector2(0, 8), Vector2(0, 1), Y], 1, 0.0, 1.9, bay)
	if (F.e as Vector2).x < 0.0:
		F = RampGround._frame([Vector2(0, 8), Vector2(0, 1), Y], -1, 0.0, 1.9, bay)
	RampGround._length(F, 7.75, 0.5, 0.0)
	ok("a pit by the wall: paved over", RampGround._backs(F, W) == "" and Array(F.back).any(func(b): return b > float(F.wide) + 1.0), str(F.get("back")))
	bay = PackedVector2Array([Vector2(-8, -8), Vector2(9, -8), Vector2(9, 4), Vector2(2, 8), Vector2(-8, 8)])
	W.edge = bay
	F = RampGround._frame([Vector2(0, 8), Vector2(0, 1), Y], int(F.turn), 0.0, 1.9, bay)
	RampGround._length(F, 7.75, 0.5, 0.0)
	ok("a wall that falls back: open ground beside the ramp", RampGround._backs(F, W) == "" and Array(F.back).all(func(b): return b < float(F.wide) + 0.61), str(F.get("back")))
	# a long flight over the plain of the rule: the higher the piazza, the longer; never over the walls' height
	r = RampGround.find([Vector2(0, 8), Vector2(0, 1), 6.0], world(flat))
	ok("5.5 m down: refused, in words", r.has("why") and str(r.why).begins_with("No room for a ramp here"), str(r))
	Ramps.cfg.open["wet"] = wet
	Households.level_at = Callable()
	_marks()
	print("Ramps on open ground: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)

## People and carts: from the piazza (a lane on it stands for it here) down the ramp to the lane and back, never through its side.
func _walk(what: String, r: Dictionary, L: Dictionary) -> void:
	r["reach"] = 1.2
	r["was"] = {"kind": "stairs", "head": r.top, "head_y": Y - 0.05, "in": r["in"]}
	var w := RampTool.new(null).as_way(r, {"kind": "stairs", "head": r.top, "top": Vector2(0, 12), "in": r["in"], "ys": [0.5], "head_y": 2.0}, [Vector2(0, 6.8), 2.0])
	var S := Ramps.shape(r)
	var pts: Array = Array(L.pts)
	var ys := pts.map(func(_p): return 0.5)
	var cut := PackedByteArray()
	cut.resize(pts.size())
	for i in pts.size():
		cut[i] = 1 if Geometry2D.is_point_in_polygon(pts[i], S) else 0
	var lanes := [{"pts": [Vector2(0, -7), Vector2(0, 0), Vector2(0, 6.6)], "ys": [2.0, 2.0, 2.0], "closed": false, "cart": false}, {"pts": pts, "ys": ys, "closed": false, "cart": false, "cut": cut},
		{"pts": w.pts, "ys": w.ys, "closed": false, "cart": false, "ramp": PlotField._all_ramp(w.pts.size()), "only_ends": true, "ground": true, "shape": S}]
	var H := Households.new()
	H.set_lanes(lanes, [])
	var far := 2 + pts.size() - 1
	var way := Movers.route(H, Vector2(0, -7), pts[-1], 0.2)
	ok(what + ": a cart gets down it", way.size() > 1 and way[-1].distance_to(pts[-1]) < 1.0, str(way.size()))
	var by_side := false
	for i in range(1, way.size()):
		for k in S.size():
			var x = Geometry2D.segment_intersects_segment(way[i - 1], way[i], S[k - 1], S[k])
			if x != null and (x as Vector2).distance_to(r.top) > 1.7 and (x as Vector2).distance_to(Ramps._line(r, r.s2) - r.f * r.wide * 0.5) > 1.4:
				by_side = true
	ok(what + ": by its head and its foot, not through its side", not by_side and Array(way).any(func(p): return Geometry2D.is_point_in_polygon(p, S)), str(way))
	for h in H.hooks(Ramps._line(r, (r.s1 + r.s2) * 0.5) + r.f * 1.2, 0.5):
		ok(what + ": beside it one goes to the lane, not on to it", H._pz[int(h[0])] != -2)
	# without the ramp's mark, steps: no cart
	H = Households.new()
	H.set_lanes([lanes[0], {"pts": pts, "ys": ys, "closed": false, "cart": false}, {"pts": [Vector2(0, 7), Vector2(0, 12)], "ys": [2.0, 0.5], "closed": false, "cart": false, "steps": true}], [])
	ok(what + ": the steps let no cart down", Movers.route(H, Vector2(0, -7), pts[-1], 0.2).size() < 2)

func _same(a, b) -> bool:
	return a.size() == b.size() and range(a.size()).all(func(i): return (a[i] as Vector2).distance_to(b[i]) < 0.002)

## The ramp r of that land, kept in a mark: the very same again, saved and loaded too, with a lane at its foot at another height; and in words where
## something is put on it.
func _stays(what: String, r: Dictionary, W: Dictionary) -> void:
	var m := {"of": "pad", "at": r.top, "in": r["in"], "foot": r.tip, "ends": [Vector2(1, 2), Vector2(3, 4)]}
	RampGround.keep(m, r)
	Ramps.reset()
	Ramps.add(m)
	Ramps.from_save(str_to_var(var_to_str(Ramps.to_save())))
	m = Ramps.made[0]
	ok(what + ": the lanes that were there first are kept too", m.ends == [Vector2(1, 2), Vector2(3, 4)], str(m.ends))
	var T := [Vector2(0, 8), Vector2(0, 1), Y]
	for a: float in [0.0, 0.5, -0.5, 1.2, -1.2]:                   # a lane from its foot, bending away to both sides, its end lying at the ramp's height
		var on: Vector2 = Ramps._line(r, float(r.s2) + 0.3) - (r.f as Vector2) * float(r.wide) * 0.5
		var L := lane([on, on + (r.e as Vector2).rotated(a) * 12.0])
		var land := func(p: Vector2) -> float: return float(r.land) if p.distance_to(on) < 1.0 else float(W.land.call(p)) + (0.3 if Array(L.pts).any(func(q): return q.distance_to(p) < 1.5) else 0.0)
		var V := world(land, [L])
		var r2 := RampGround.stand(T, V, m)
		ok(what + ": a lane led to its foot (%.1f) moves nothing of it" % a, r2.has("o") and _same(Ramps.shape(r2), Ramps.shape(r)) and _same(Ramps.way(r2)[0], Ramps.way(r)[0]) and absf(float(r2.low) - float(r.low)) < 0.001 and absf(float(r2.tilt) - float(r.tilt)) < 0.001, str(r2.get("why")))
		ok(what + ": and a cart goes on from there (%.1f)" % a, r2.has("met") and r2.met.get("cart", false), str(r2.get("met")))
	var mid := Ramps._line(r, (float(r.s1) + float(r.s2)) * 0.5) - (r.f as Vector2) * float(r.wide) * 0.5
	ok(what + ": something put on it: in words", str(RampGround.stand(T, world(W.land, [], [[box(mid.x, mid.y), "building"]]), m).get("why", "")).contains("a building is in the way"))
	ok(what + ": something close beside it: it stays", RampGround.stand(T, world(W.land, [], [], [[box(mid.x + r.f.x * 1.85, mid.y + r.f.y * 1.85, 0.3), "building"]]), m).has("o"))
	ok(what + ": the piazza at another height: to be found anew", RampGround.stand([T[0], T[1], Y + 0.25], W, m).is_empty())
	Ramps.reset()

func _marks() -> void:
	Ramps.reset()
	Ramps.add({"of": "pad", "at": Vector2(0, 8), "in": Vector2(0, 1), "foot": Vector2(0, 16), "turn": -1, "slant": 0.25, "clear": 1.9})
	Ramps.add({"of": "pad", "at": Vector2(5, 8), "in": Vector2(0, 1), "steps": true, "foot": Vector2(5, 12)})
	Ramps.from_save(str_to_var(var_to_str(Ramps.to_save())))
	var m: Dictionary = Ramps.made[0]
	ok("the marks come back from a save", Ramps.made.size() == 2 and m["in"] == Vector2(0, 1) and m.foot == Vector2(0, 16) and int(m.turn) == -1 and float(m.slant) == 0.25 and float(m.clear) == 1.9 and Ramps.made[1].steps == true)

	ok("no words speak of a quay at its foot any more", not Ramps.cfg.words.has("no_land"))
	Ramps.reset()
	ok("a new game forgets them", Ramps.made.is_empty())
