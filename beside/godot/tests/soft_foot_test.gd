extends SceneTree
## V10: the soft foot of painted houses (scripts/soft_foot.gd): how much dirt lies where, nothing in doorways or on steps, the same every time.
## godot --headless --path godot -s tests/soft_foot_test.gd

const Soft := preload("res://scripts/soft_foot.gd")
var checks := 0
var failed := 0


class Quays:
	var list := []
	func standing() -> Array:
		return list


class Steps:
	var at := Vector2.INF
	func height(p: Vector2) -> float:
		return 5.1 if p.distance_to(at) < 0.8 else -INF


class Plan:
	var houses := []
	var wedges := []
	var lines := []
	var half_w := 1.5
	var cfg := {"hill": {"base": {"batter": 0.09, "batter_lane": 0.04, "batter_max": 0.32}}}
	func nearest_sample(_p: Vector2) -> Array:
		return [-1, 0, 99.0]


## Just enough of a town: one house of 6 by 8 metres, its front (wall 0) on paving, a yard behind it.
class Town:
	var plots := Plan.new()
	var yards := []
	var lane_ys := []
	var _lane_looks := {}
	var house_nodes := {}
	var door_steps := Steps.new()
	var up := 5.0
	var quay := Quays.new()
	func quays() -> Quays:
		return quay
	func _pave_y(_p: Vector2) -> float:
		return up
	func _wall(h: Dictionary, i: int) -> Dictionary:
		var p: Vector2 = h.local[i]
		var q: Vector2 = h.local[(i + 1) % 4]
		var dir := (q - p).normalized()
		var out := Vector2(-dir.y, dir.x)
		if out.dot((p + q) * 0.5 - (h.c as Vector2)) < 0.0:
			out = -out
		return {"p": p, "q": q, "len": p.distance_to(q), "dir": dir, "out": out, "face": h.faces[i]}


func ok(what: String, yes: bool) -> void:
	checks += 1
	if not yes:
		failed += 1
		print("  FAILED: ", what)


func _init() -> void:
	PlotField.hill = false
	Soft.ready()
	# how much, by the place
	ok("a yard has more than a front on the paving", Soft.amount("yard", false, "middle") > Soft.amount("paved", true, "middle"))
	ok("a piazza has less than a lane", Soft.amount("piazza", true, "middle") < Soft.amount("paved", true, "middle", 5) + 0.001)
	ok("an earthy lane has more than a fine one", Soft.amount("paved", false, "middle", 1) > Soft.amount("paved", false, "middle", 5))
	ok("the rich keep theirs cleaner than the poor", Soft.amount("paved", true, "rich") < Soft.amount("paved", true, "poor"))
	ok("nothing where nothing may lie", Soft.amount("", false, "poor") == 0.0)
	for place in ["paved", "piazza", "yard", "earth"]:
		for wealth in ["poor", "middle", "rich"]:
			for look in 6:
				var k := Soft.amount(place, false, wealth, look)
				ok("between none and all", k >= 0.0 and k <= 1.0)
	# along the wall
	var gaps := [[3.0, 0.5, "door"], [6.0, 0.8, "shop"]]
	ok("nothing in the doorway", Soft.past_doors(3.0, gaps) == 0.0 and Soft.past_doors(3.55, gaps) == 0.0)
	ok("all of it well beside the door", is_equal_approx(Soft.past_doors(1.0, gaps), 1.0))
	ok("a little along a shop front", Soft.past_doors(6.0, gaps) > 0.0 and Soft.past_doors(6.0, gaps) < 0.6)
	var last := 0.0
	for i in 20:
		var k := Soft.past_doors(3.5 + i * 0.05, [gaps[0]])
		ok("it comes back without a jump", k >= last and k - last < 0.2)
		last = k
	# wherever the door is, nothing hangs in it: the dirt between two places is what lies between their amounts
	for i in 60:
		var g := [[0.8 + i * 0.1, 0.5, "door" if i % 2 == 0 else "boat"]]
		var us := Soft.places(8.0, float(Soft.cfg.step), g)
		var most := 0.0
		for k in us.size() - 1:
			for j in 21:
				var u := lerpf(us[k], us[k + 1], j / 20.0)
				if absf(u - float(g[0][0])) < 0.5:
					most = maxf(most, lerpf(Soft.past_doors(us[k], g, true), Soft.past_doors(us[k + 1], g, true), j / 20.0))
		ok("nothing hangs in a doorway at %.1f m" % float(g[0][0]), most < 0.001 and us[0] == 0.0 and us[-1] == 8.0)
	# one house in a little town
	var t := Town.new()
	var node := Node3D.new()
	var bay := {"ground": "door", "u": 3.0, "i": 0, "nominal": 1.2, "w": 1.2}
	node.set_meta("info", {"plinth": false, "walls": [{"bays": [bay]}, {"bays": []}, {"bays": []}, {"bays": []}]})
	var local := [Vector2(0, 0), Vector2(6, 0), Vector2(6, 8), Vector2(0, 8)]
	var h := {"key": "a", "m": Vector2(3, 4), "c": Vector2(3, 4), "local": local, "poly": local, "floor_y": 5.1, "faces": ["lane", "party", "yard", "open"], "wealth": "middle", "seed": 7}
	t.plots.houses = [h]
	t.plots.wedges = [[Vector2(-1, -2), Vector2(7, -2), Vector2(7, 0), Vector2(-1, 0)]]
	t.yards = [{"poly": [Vector2(-1, 8), Vector2(7, 8), Vector2(7, 11), Vector2(-1, 11)], "y": 5.1}]
	t.house_nodes = {"a": node}
	var s := Soft.new()
	s.f = t
	s._look_round([])
	ok("before the front lies paving, at its height", s.spot(Vector2(3, -0.2))[0] == "paved" and absf(float(s.spot(Vector2(3, -0.2))[1]) - 5.036) < 0.001)
	ok("behind it a yard", s.spot(Vector2(3, 8.3))[0] == "yard" and absf(float(s.spot(Vector2(3, 8.3))[1]) - 5.12) < 0.001)
	ok("inside a house nothing", s.spot(Vector2(3, 4))[0] == "")
	var a: Dictionary = s._part(h)
	ok("something was laid", (a.v as PackedVector3Array).size() > 40 and (a.i as PackedInt32Array).size() % 3 == 0)
	ok("every triangle has its corners", (a.i as PackedInt32Array).size() > 0 and Array(a.i).max() < a.v.size() and a.v.size() == a.uv.size() and a.v.size() == a.uv2.size() and a.v.size() == a.c.size())
	var front := 0.0
	var back := 0.0
	var door := 0.0
	var party := 0
	var hang := 0.0
	for i in a.v.size():
		var v: Vector3 = a.v[i]
		if v.z < 0.01:
			front = maxf(front, a.c[i].r)
			if absf(v.x - 3.0) < 0.5:
				door = maxf(door, a.c[i].r)
		if v.z > 8.0:
			back = maxf(back, a.c[i].r)
		if v.x > 6.01 and v.z > 0.5 and v.z < 7.5:
			party += 1
		if a.uv2[i].x < 0.5 and v.z < -0.1 and v.x > 0.0 and v.x < 6.0:
			hang = maxf(hang, absf(v.y - 5.036))
	ok("more at the back than at the front", back > front and front > 0.0)
	ok("none in the doorway", door == 0.0)
	ok("none against the neighbour's wall", party == 0)
	ok("the soil lies on the paving, not over it", hang < 0.03)
	# the soil goes on over the same ground, not over a step or on to other ground higher up
	ok("it goes on over the same level ground", Soft._goes_on(["paved", 5.0, 3], ["paved", 5.02, 3], 0.7))
	ok("it goes on up a slope", Soft._goes_on(["earth", 5.0, 0], ["earth", 5.3, 0], 0.7))
	ok("it stops at a step", not Soft._goes_on(["earth", 5.0, 0], ["earth", 5.7, 0], 0.7))
	ok("it stops where a landing begins", not Soft._goes_on(["paved", 5.0, 3], ["earth", 5.15, 0], 0.7))
	ok("it stops where nothing may lie", not Soft._goes_on(["", 5.0, 0], ["", 5.0, 0], 0.7))
	var corner := 0.0
	for i in a.v.size():
		if a.uv2[i].x < 0.5 and absf(a.v[i].x) < 0.01 and a.v[i].z < 0.01:
			corner = maxf(corner, a.c[i].r)
	ok("no cut edge of soil at a corner with other ground round it", corner == 0.0)
	var lie := {"grass": 0, "leafy": 0, "chip": 0}
	for kind in a.small:
		for e: Array in a.small[kind]:
			var p: Vector3 = (e[0] as Transform3D).origin
			lie[kind] += 1
			ok("no %s in a house, none at the door" % kind, s.spot(Vector2(p.x, p.z))[0] != "" and not (p.z < 0.0 and absf(p.x - 3.0) < 0.6))
			if kind == "chip":
				ok("loose stones lie in the yard, by its wall, on the ground", p.z > 8.0 and p.z < 9.1 and absf(p.y - 5.13) < 0.05)
	ok("there are loose stones", lie.chip > 5)
	ok("the same a second time", hash(s._part(h)) == hash(a))
	# KA1: the same house of bare stone: only along the paving, nothing in the doorway, no loose stones (it has its own on open earth), and its stone is told apart
	var r: Dictionary = s._part(h, true)
	var bare_front := 0.0
	var bare_door := 0.0
	var bare_back := 0
	var told := true
	for i in r.v.size():
		var v: Vector3 = r.v[i]
		bare_front = maxf(bare_front, r.c[i].r)
		bare_back += 1 if v.z > 0.5 else 0
		if absf(v.x - 3.0) < 0.5:
			bare_door = maxf(bare_door, r.c[i].r)
		if r.uv2[i].x > 0.5:
			told = told and r.c[i].a == 0.0
	ok("bare stone gets it on paving, as much as a painted front", is_equal_approx(bare_front, front) and (r.i as PackedInt32Array).size() > 0)
	ok("none in its doorway", bare_door == 0.0)
	var join := 0.0                                          # (the drawing leaves the first 5 cm of the strip out, so it has to begin 5 cm inside the wall)
	for i in r.v.size():
		if r.uv2[i].x < 0.5 and r.uv[i].y == 0.0:
			join = maxf(join, absf(r.v[i].z - 0.05))
	ok("the dirt on the paving begins right at the bare stone", join < 0.02)
	ok("nothing where no paving lies", bare_back == 0)
	ok("its wall is told from a painted one", told and Array(a.c).all(func(c: Color) -> bool: return c.a == 1.0))
	ok("no loose stones from here", r.small.chip.is_empty())
	ok("its weeds stand on the paving, none at the door", (r.small.grass + r.small.leafy).all(func(e: Array) -> bool: return (e[0] as Transform3D).origin.z < 0.0 and absf((e[0] as Transform3D).origin.x - 3.0) > 0.6))
	ok("the damp on bare stone is only a little darker", Soft.cfg.bare.stone[1] >= 0.6 and Soft.cfg.bare.moss[1] >= 0.6 and Soft.cfg.bare.stone[1] > Soft.cfg.wall.stone[1])
	var kept_paving: Array = t.plots.wedges
	t.plots.wedges = []
	s._look_round([])
	ok("a bare house with no paving before it is left as it was", (s._part(h, true).v as PackedVector3Array).is_empty() and (s._part(h, true).small.grass as Array).is_empty())
	t.plots.wedges = kept_paving
	s._look_round([])
	# nothing on a quay
	t.quay.list = [{"poly": [Vector2(-1, 8), Vector2(7, 8), Vector2(7, 9), Vector2(-1, 9)]}]
	var sq := hash(s._squares())
	s._look_round([])
	var quayside: Dictionary = s._part(h)
	var there := 0.0
	for i in quayside.v.size():
		if quayside.v[i].z > 8.0:
			there = maxf(there, quayside.c[i].r)
	ok("nothing lies on a quay", there == 0.0 and s.on_quay(Vector2(3, 8.5)) and s.spot(Vector2(3, 8.5))[0] == "" and quayside.small.chip.is_empty())
	t.quay.list = []
	ok("a quay is noticed", sq != hash(s._squares()))
	s._look_round([])
	# the floor of a yard: every point knows how far it is from the nearest side
	for size: Vector2 in [Vector2(8, 3), Vector2(3, 1.4), Vector2(1.6, 6)]:
		var mb := MeshBuilder.new()
		Soft.yard_floor(mb, [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)], 2.0)
		var fv: PackedVector3Array = mb.surf.yard_earth.v
		var fu: PackedVector2Array = mb.surf.yard_earth.uv
		var wrong := 0.0
		var area := 0.0
		for i in fv.size():
			wrong = maxf(wrong, absf(fu[i].x - minf(minf(fv[i].x, size.x - fv[i].x), minf(fv[i].z, size.y - fv[i].z))))
		for i in range(0, fv.size(), 3):
			area += (fv[i + 1] - fv[i]).cross(fv[i + 2] - fv[i]).length() * 0.5
		ok("the yard's floor knows its walls and has no hole", wrong < 0.01 and absf(area - size.x * size.y) < 0.01)
	# how dark it may get: never half as bright in the picture (0.5 there is 0.22 of the light)
	var near: Array = Soft.cfg.shade.near
	ok("close by the game's own dark in corners does the work", near[0] < near[1] and near[2] <= 0.2 and near[3] <= 0.6 and near[4] >= 1.0)
	Soft.corners(false)
	var alone: Vector4 = Soft.material().get_shader_parameter("near")
	Soft.corners(true)
	var there2: Vector4 = Soft.material().get_shader_parameter("near")
	ok("without that dark the foot makes its own close by too", alone.z == 1.0 and alone.w == 1.0 and is_equal_approx(there2.z, near[2]))
	ok("never darker than Adam wants it", pow(float(Soft.cfg.shade.least), 1.0 / 2.2) > 0.55 and float(Soft.cfg.shade.reach) >= 0.2 and float(Soft.cfg.shade.reach) <= 0.35)
	t.door_steps.at = Vector2(1.0, -0.2)
	var c: Dictionary = s._part(h)
	var on := 0.0
	for i in c.v.size():
		if c.v[i].z < 0.01 and absf(c.v[i].x - 1.0) < 0.7:
			on = maxf(on, c.c[i].r)
	ok("nothing on the steps at a door", on == 0.0)
	h.floor_y = 7.0                                          # on a base two metres high: the dirt lies at the base's foot
	var d: Dictionary = s._part(h)
	var high := -INF
	for i in d.v.size():
		if d.v[i].z < 0.0:
			high = maxf(high, d.v[i].y)
	ok("on a tall base the plaster above stays clean", high < 5.036 + float(Soft.cfg.wall.high) + 0.01 and high < 7.0)
	# on a tall base the dirt reaches the corner of the leaning base, not only that of the plaster above it
	h.faces = ["open", "party", "yard", "open"]
	t.plots.wedges = []
	t.yards = [{"poly": [Vector2(-9, -9), Vector2(16, -9), Vector2(16, 18), Vector2(-9, 18)], "y": 5.0}]
	s._look_round([])
	var tall: Dictionary = s._part(h)
	var far := Vector2(9.0, 9.0)
	for i in tall.v.size():
		if tall.uv2[i].x > 0.5 and tall.v[i].y < 5.05:
			far = Vector2(minf(far.x, tall.v[i].x), minf(far.y, tall.v[i].z))
	var stands: float = Soft._face(5.0, 7.0, 0.09, 0.32, false)
	var both := false
	for i in tall.v.size():
		both = both or (tall.uv2[i].x > 0.5 and Vector2(tall.v[i].x, tall.v[i].z).distance_to(Vector2(-stands, -stands)) < 0.03)
	ok("it reaches round the corner of a leaning base", stands > 0.15 and both and absf(far.x + stands) < 0.03 and absf(far.y + stands) < 0.03)
	h.faces = ["lane", "party", "yard", "open"]
	# where the wall beside the neighbour's begins: flush with it the soil runs on, where the neighbour turns away it fades out
	var beside := {"poly": [Vector2(6, 0), Vector2(12, 0), Vector2(12, 8), Vector2(6, 8)]}
	for flush in [true, false]:
		if not flush:
			beside.poly = [Vector2(6, 2), Vector2(12, 2), Vector2(12, 8), Vector2(6, 8)]
		t.plots.houses = [h, beside]
		s._look_round([])
		var row: Dictionary = s._part(h)
		var at_end := 0.0
		for i in row.v.size():
			if row.uv2[i].x < 0.5 and row.v[i].z < 0.0 and absf(row.v[i].x - 6.0) < 0.01:
				at_end = maxf(at_end, row.c[i].r)
		ok("the soil runs on along a flush neighbour and fades where he turns away", (at_end > 0.0) == flush)
	# a house is looked at again when something within reach changes, not for something far away
	var was := Soft._near(h, s._squares())
	ok("the same town, the same key", was == Soft._near(h, s._squares()))
	t.plots.wedges.append([Vector2(60, 60), Vector2(64, 60), Vector2(64, 64)])
	ok("paving far away does not touch it", was == Soft._near(h, s._squares()))
	t.plots.wedges.append([Vector2(6, -3), Vector2(9, -3), Vector2(9, 0)])
	ok("paving beside it does", was != Soft._near(h, s._squares()))
	node.free()
	print("soft_foot_test: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)
