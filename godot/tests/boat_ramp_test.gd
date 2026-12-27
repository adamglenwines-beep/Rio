extends SceneTree
## Y6 (26 Dec 2026): the sums behind the new boat ramp, bollards and winch: run with
##   godot --headless --path godot -s tests/boat_ramp_test.gd
var n := 0
var bad := 0


func ok(yes: bool, what: String, more := "") -> void:
	n += 1
	if not yes:
		bad += 1
		print("  FAILED: ", what, " ", more)


func _initialize() -> void:
	_go.call_deferred()


## N11: a ramp that is still being built: when it is finished, and that its stones are the finished ramp's own, each with its turn.
func _works(root_: Node3D) -> void:
	Coin.ready()
	HarbourSite.reset()
	var day := float(Coin.cfg.rent.every_seconds)
	var night := float(Coin.cfg.day.night_from)
	ok(float(BoatRamp.cfg.build.days) == 1.0, "it takes one day")
	for at_: float in [0.0, 0.3, 0.87, 0.95]:                    # begun at dawn, by day, at dusk, at night
		Records.today = 3
		Coin.clock = at_ * day
		HarbourSite.reset()
		var s := {"kind": "slipway", "at": Vector2(3, 5), "dir": Vector2(0, 1), "site": HarbourSite.begin_timed({"coin": 40}, day)}
		ok(HarbourSite.is_one(s) and HarbourSite.timed(s) and not HarbourSite.waits(s) and HarbourSite.wants(s.site).is_empty(), "it wants no goods")
		var was := -1.0
		var on_way := true
		for k in 100:
			var t := (3.0 + at_ + k / 100.0) * day
			Records.today = int(t / day)
			Coin.clock = fposmod(t, day)
			var L := HarbourSite.laid(s)
			on_way = on_way and float(L[0]) >= was - 0.0001 and not HarbourSite.timed_over(s)
			if k == 0:
				on_way = on_way and float(L[0]) < 0.001
			was = L[0]
		ok(on_way and was > 0.95, "begun at %.2f of the day it goes up all day and is not finished before" % at_, "%.3f" % was)
		Records.today = 4
		Coin.clock = at_ * day + 0.01
		ok(HarbourSite.timed_over(s) and float(HarbourSite.laid(s)[0]) > 0.999, "a day later it is")
	ok(is_equal_approx(HarbourSite.light(day * (2.0 + night)), HarbourSite.light(day * 2.99)), "nothing is laid at night")
	ok(int(HarbourSite.back(HarbourSite.begin_timed({"coin": 40, "stone": 6}, day), 0.5).coin) == 20, "half of its coin comes back")
	HarbourSite.reset()
	Records.today = 0
	Coin.clock = 0.0
	var s2 := {"kind": "slipway", "at": Vector2(10, 20), "dir": Vector2(0, 1), "out": 2.0}
	var W := RampLaying.new(s2, {"long": 4.0}, 1.2, func(p: Vector2) -> float: return -0.2 * p.y + 3.5)
	var plain: MeshInstance3D = BoatRamp.lay(root_, s2.at, s2.dir, 1.2, W.slope, W.length, Color(0.85, 0.78, 0.65), "open")
	var works: MeshInstance3D = BoatRamp.lay(root_, s2.at, s2.dir, 1.2, W.slope, W.length, Color(0.85, 0.78, 0.65), "open", W)
	var A: Array = plain.mesh.surface_get_arrays(0)
	var B: Array = works.mesh.surface_get_arrays(0)
	var spots := {}
	for v: Vector3 in A[Mesh.ARRAY_VERTEX]:
		spots[v.snapped(Vector3.ONE * 0.001)] = true
	var other := 0
	for v: Vector3 in B[Mesh.ARRAY_VERTEX]:
		other += 0 if spots.has(v.snapped(Vector3.ONE * 0.001)) else 1
	ok(other == 0, "its stones are the finished ramp's own", str(other))
	var one := true
	var T: PackedVector2Array = B[Mesh.ARRAY_TEX_UV2]
	var I: PackedInt32Array = B[Mesh.ARRAY_INDEX]
	for i in range(0, I.size(), 3):
		one = one and T[I[i]].x == T[I[i + 1]].x and T[I[i]].x == T[I[i + 2]].x and T[I[i]].x > 0.0 and T[I[i]].x < 0.97
	var bent := PackedVector2Array()                             # a way that bends to one side behind the ramp, as to a piazza
	var ys := PackedFloat32Array()
	for i in 24:
		bent.append(Vector2(10, 20.6) + Vector2(1.0 - cos(i * 0.05), -sin(i * 0.05)) * 6.0)
		ys.append(1.2)
	var way := {"line": bent, "ys": ys, "steps": 0, "long": 7.0, "half": 2.2}
	var F := RampLaying.new(s2, way, 1.2, func(_p: Vector2) -> float: return -2.0)
	var hold := Node3D.new()
	root_.add_child(hold)
	F.fill(hold, func(_p: Vector2) -> float: return -2.0)
	var far_ := 0.0
	var reach := 0.0
	for v: Vector3 in (hold.find_child("Fill", true, false) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.z < 19.9:
			far_ = maxf(far_, RampJoin.beside(way, Vector2(v.x, v.z))[1])
			reach = maxf(reach, RampJoin.beside(way, Vector2(v.x, v.z))[0])
	ok(far_ < 2.2 and far_ > 2.0 and reach > 6.8, "the fill lies between the walls of a way that bends, to its end", "%.2f %.2f" % [far_, reach])
	ok(one, "no stone is torn: all its corners have one turn, and it is laid before the day is over")
	ok(W.turn(Vector3(10, 0, 26), QuayLaying.WALL) < W.part("setts", 0.0) and W.part("setts", 1.0) < W.part("winch", 0.0), "walls first, then setts, the winch last")


func _go() -> void:
	BoatRamp.ready()
	PropKit.ready()
	BeachHaul.ready()
	RopeToss.ready()
	var C := BoatRamp.cfg
	var slope := tan(deg_to_rad(16.7))
	var deck := 1.2
	var root_ := Node3D.new()
	root.add_child(root_)
	_works(root_)
	var lay := func(at: Vector2) -> MeshInstance3D: return BoatRamp.lay(root_, at, Vector2(0, 1), deck, slope, 7.0, Color(0.85, 0.78, 0.65), "open")
	var a: MeshInstance3D = lay.call(Vector2(10, 20))
	ok(BoatRamp.last_tris > 5000 and BoatRamp.last_tris < 13000, "a ramp has 5,000 to 13,000 triangles near by", str(BoatRamp.last_tris))
	var lods: Array = RenderingServer.mesh_get_surface(a.mesh.get_rid(), 0).get("lods", [])
	ok(lods.size() >= 3, "and Godot has lighter versions of it", str(lods.size()))
	ok(a.mesh.get_surface_count() == 1, "all in one draw")
	var V: PackedVector3Array = a.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	BoatRamp._laid.clear()                                        # (laid anew, as after a load)
	var b: MeshInstance3D = lay.call(Vector2(10, 20))
	ok(V == b.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], "the same place gives the same stones")
	var c: MeshInstance3D = lay.call(Vector2(14, 20))
	ok(V != c.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], "another place gives others")
	# nothing on the slope stands over the plane of the men's feet but the timbers and the kerb
	var R: Dictionary = C.runner
	var K: Dictionary = C.kerb
	var most := -9.0
	var timber := -9.0
	var kerb := -9.0
	var wide := 0.0
	for v in V:
		wide = maxf(wide, absf(v.x))
		if v.z < 0.8 or v.z > 6.5:
			continue
		var up := v.y - (deck - 0.03 - v.z * slope)
		if absf(v.x) > float(K["in"]) - 0.03:
			kerb = maxf(kerb, up)
		elif absf(absf(v.x) - float(R.x)) < float(R.wide) * 0.5 + 0.12:
			timber = maxf(timber, up)
		else:
			most = maxf(most, up)
	ok(most < 0.012, "the setts lie no higher than the plane people and boats go by", "%.3f" % most)
	ok(kerb > 0.08 and kerb < 0.24, "the kerb stands 8 to 24 cm over it", "%.3f" % kerb)
	ok(wide < 1.93, "the ramp is no wider than its walls and their caps", "%.2f" % wide)
	# the boat: its bottom lies on the timbers, its keel hangs free between them
	var tilt := cos(atan(slope))
	var water := float(BeachHaul.cfg.boat.keel) * tilt                    # its waterline over that plane, square to the slope
	var boat := GozzoNew.make("", {})
	root.add_child(boat)
	var edge := float(R.x) - float(R.wide) * 0.5
	var low := 9.0
	var keel := 9.0
	for mi: MeshInstance3D in boat.find_children("Hull", "MeshInstance3D", true, false):
		var H := mi.mesh.surface_get_arrays(0)
		var HV: PackedVector3Array = H[Mesh.ARRAY_VERTEX]
		var HI: PackedInt32Array = H[Mesh.ARRAY_INDEX]
		for t in range(0, HI.size(), 3):
			for q in 3:
				var u := HV[HI[t + q]]
				var w := HV[HI[t + (q + 1) % 3]]
				if absf(u.z) > 1.6 or absf(w.z) > 1.6:
					continue
				keel = minf(keel, u.y)
				for x: float in [edge, edge + 0.05]:
					if (u.x - x) * (w.x - x) <= 0.0 and absf(u.x - w.x) > 0.00001:
						low = minf(low, lerpf(u.y, w.y, (x - u.x) / (w.x - u.x)))
	var gap := water + low - float(R.top)
	ok(gap > -0.012 and gap < 0.03, "the boat's bottom lies on the timbers", "%.3f" % gap)
	ok(water + keel > -float(C.keel.deep) - 0.012, "and its keel in the way worn for it, not in the stones", "%.3f" % (water + keel))
	boat.free()
	# the winch: his crank is where the men's work has it, and the other one swings clear of the bollard
	var W: Dictionary = BeachHaul.cfg.winch
	var T: AABB = BoatRamp.turning(float(W.arm), float(W.aside)).get_aabb()
	ok(absf(T.position.x + float(W.aside) + 0.19) < 0.01, "his handle reaches as far as it did", "%.3f" % T.position.x)
	ok(float(C.winch.cheek[0]) < float(W.arm) + 0.03 and float(W.axle) - float(W.arm) > 0.3, "nothing that turns touches the ground")
	var post := Vector2(C.bollards.at[0], C.bollards.at[1])
	var head := 0.0
	for s in C.bollard.shape:
		head = maxf(head, float(s[0]))
	var near := 9.0
	var X := RampWinch.lies()
	for i in 24:
		var t := TAU * i / 24.0
		for x: float in [0.47, float(C.winch.second)]:
			var p := X * Vector3(x, float(W.axle) + cos(t) * float(W.arm), sin(t) * float(W.arm))
			if p.y < 0.75:
				near = minf(near, Vector2(p.x, p.z).distance_to(post))
	ok(near > head + 0.04, "the second crank swings clear of the bollard", "%.2f" % near)
	# N13: the winch in the middle of the ramp's top, its rope straight down to the bow, the bow short of it, and room to walk by
	ok(absf(X.origin.x) < 0.01 and absf(X.basis.z.x) < 0.01, "the winch stands in the middle of the ramp's top and looks straight down it", str(X.origin))
	var frame: AABB = X * BoatRamp.trestle(float(W.axle)).get_aabb()
	frame = frame.merge(X * AABB(T.position + Vector3(0, float(W.axle), 0), T.size))      # (and its two cranks, as they turn)
	var gozzo := GozzoNew.make("", {})
	root.add_child(gozzo)
	var bow := 9.0
	for mi: MeshInstance3D in gozzo.find_children("Hull", "MeshInstance3D", true, false):
		bow = minf(bow, float((JSON.parse_string(FileAccess.get_file_as_string("res://data/harbour.json")) as Dictionary).slipway.rest) - mi.mesh.get_aabb().end.z)
	gozzo.free()
	ok(bow - frame.end.z > 0.2 and bow - frame.end.z < 1.2, "the boat stops just short of it", "%.2f" % (bow - frame.end.z))
	ok(frame.position.x > -1.0 and frame.end.x < 1.0, "it leaves more than half a metre of the top free at either side", "%.2f to %.2f" % [frame.position.x, frame.end.x])
	# N13: he goes round the child that still stands beside the bow
	var kid := Vector2(1.4, 1.1)
	var nearest_ := 9.0
	for k in 31:
		nearest_ = minf(nearest_, BeachHaul.round_child(Vector2(1.3, 0.3).lerp(Vector2(1.25, 2.3), k / 30.0), Vector2(1.3, 0.3), kid).distance_to(kid))
	ok(nearest_ > 0.4, "the man goes round the child, not through it", "%.2f" % nearest_)
	ok(BeachHaul.round_child(Vector2(1.3, 0.3), Vector2(1.3, 0.3), kid) == Vector2(1.3, 0.3), "and sets off from where he stood")
	# and the ways of the men and of those who step ashore
	var ways := [BeachHaul.winch_way(Vector2(W.leaves[0], 3.0), true), BeachHaul.winch_way(Vector2(W.comes[0], 3.0 - float(W.comes[1])), false)]
	var A: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/foot_ways.json")) as Dictionary).ashore
	var by := PackedVector2Array([Vector2(A.ramp[1] * RampWinch.side(), A.ramp[0])])      # (N13: on the side of the crank)
	for q in A.past_bow:
		by.append(Vector2(q[1] * RampWinch.side(), q[0]))
	ways.append(by)
	for i in ways.size():
		var free := 9.0
		for sd: float in [-1.0, 1.0]:
			for k in (ways[i] as PackedVector2Array).size() - 1:
				var z: PackedVector2Array = ways[i]
				free = minf(free, Geometry2D.get_closest_point_to_segment(Vector2(post.x * sd, post.y), z[k], z[k + 1]).distance_to(Vector2(post.x * sd, post.y)))
				free = minf(free, Geometry2D.get_closest_point_to_segment(Vector2(C.bollards.coil[0], C.bollards.coil[1]), z[k], z[k + 1]).distance_to(Vector2(C.bollards.coil[0], C.bollards.coil[1])))
		ok(free > 0.42, "way %d is clear of bollards and coil" % i, "%.2f" % free)
	# how high he stands on his way
	ok(BoatRamp.step_up(0.5, 2.0, slope) == 0.0, "on the stones he stands on the stones")
	ok(absf(BoatRamp.step_up(2.2, 0.4, slope) - (0.4 * slope + 0.03)) < 0.001, "beside the top he stands on the landing")
	ok(BoatRamp.step_up(1.66, 2.0, slope) > 0.08, "on the kerb on the kerb")
	var was := 0.0
	var jump := 0.0
	for i in 200:
		var u := BoatRamp.step_up(0.9 + i * 0.01, 1.5, slope)
		jump = maxf(jump, absf(u - was))
		was = u
	ok(jump < 0.04, "and he steps up, he does not jump", "%.3f" % jump)
	# the bollard and the loop that is tossed on to it
	StoneRun.set_on("boat_ramp", true)
	var L := RopeToss.loop()
	var top := float(C.bollard.shape[C.bollard.shape.size() - 1][1])
	for aside: float in [-2.0, 0.0, 2.0]:
		var y := RopeToss.rests_at(aside)
		ok(float(L.round_stone) > BoatRamp._waist(y) + 0.008, "the loop lies round the stone, not in it (%.0f)" % aside, "%.3f over %.3f" % [float(L.round_stone), BoatRamp._waist(y)])
		ok(BoatRamp._waist(y + 0.12) > float(L.round_stone), "and the head holds it (%.0f)" % aside)
		ok(y - 0.02 > 0.225 + float(C.bollard.rope) * 1.92 * int(C.bollard.turns) + 0.0 - 0.03, "above the turns of rope (%.0f)" % aside, "%.3f" % y)
		ok(y + float(L.over) > top + 0.02, "it comes down from over the head (%.0f)" % aside)
	ok(float(L.across) * 0.5 > head + 0.01, "and is wide enough to go over it", "%.3f" % head)
	ok(float(Quay.cfg.things.bollard_r if not Quay.cfg.is_empty() else 0.3) >= float(C.bollard.foot[0]) * 0.5, "the room people keep round a bollard is as wide as its foot")
	StoneRun.set_on("boat_ramp", false)
	ok(RopeToss.loop() == RopeToss.cfg.loop, "with the old bollards the loop is as it was")
	StoneRun.set_on("boat_ramp", true)
	for v in ["Plain", "Roped"]:
		var p := PropKit.add(root_, "bollard_stone", Vector3(3, 0, 4), 0.0, v)
		ok(p.find_children("Bollard", "MeshInstance3D", true, false).size() == 1, "the new bollard is put in the place of the old one: " + v)
		var q := PropKit.add(root_, "bollard_stone", Vector3(3, 0, 4), 0.0, v)
		ok((p.get_child(0) as MeshInstance3D).mesh == (q.get_child(0) as MeshInstance3D).mesh, "one mesh for all of a kind: " + v)
	_lip()
	print("boat_ramp_test: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)


## K5: the worn upper end at open ground: on a beach that rises away from it, on a steeper hillside, and on one that falls to one side.
func _lip() -> void:
	SandEdge.numbers()
	LaneStone.ready()
	var L := RampLip.cfg()
	var hw := RampJoin.half_of({})
	var lands := {"sand": func(p: Vector2) -> float: return 1.1 - p.y * 0.12, "hillside": func(p: Vector2) -> float: return 1.0 - p.y * 0.42, "aslant": func(p: Vector2) -> float: return 1.12 - p.y * 0.15 - p.x * 0.05}
	for name: String in lands:
		var ground: Callable = lands[name]
		var c := Vector2(0, 0)
		var t := Vector2(0, -1)                                    # (on past its end is up the beach)
		var at := Vector2(3, 5)
		var stops := [RampLip.kerb_stops(at, 0, c - t.orthogonal() * hw, t, 1.2, ground), RampLip.kerb_stops(at, 1, c + t.orthogonal() * hw, t, 1.2, ground)]
		var mb := MeshBuilder.new()
		RampLip.paving(mb, "lip", at, c, t, hw, 1.7, func(_s: float) -> float: return 1.15, stops, ground)
		var mesh := mb.commit({"lip": StandardMaterial3D.new()})
		var A := mesh.surface_get_arrays(0)
		var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
		var U: PackedVector2Array = A[Mesh.ARRAY_TEX_UV]
		var gap := -9.0                                             # how far its outermost points hang over the ground
		var starts := 0.0                                           # and how far off the plain paving's height it is where it joins that
		var far := -9.0
		for i in V.size():
			if U[i].x > 1.55:
				gap = maxf(gap, V[i].y - float(ground.call(Vector2(V[i].x, V[i].z))))
			if V[i].z > 1.69 and absf(V[i].x) < hw - 0.3:
				starts = maxf(starts, absf(V[i].y - 1.15))
			if U[i].x < 1.0:
				far = maxf(far, -V[i].z)
		ok(gap < 0.03, "the outer edge lies in the ground: " + name, "%.3f" % gap)
		ok(starts < 0.001, "and its beginning on the paving: " + name, "%.3f" % starts)
		ok(far < 0.5, "the paving is hardly longer than it was: " + name, "%.2f" % far)
		var foot := LaneStone.Foot.new(ground)
		var free := func(_p: Vector2) -> bool: return true
		var S := RampLip.stones(foot, at, c, t, hw, 1.15, stops, ground, Color(0.85, 0.78, 0.65), free)
		var W: PackedVector3Array = S.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var most := -9.0
		var least := 9.0
		for v in W:
			var up := v.y - float(ground.call(Vector2(v.x, v.z)))
			most = maxf(most, up)
			least = minf(least, up)
		ok(most > 0.0 and most < 0.09, "the single stones stand no more than 9 cm out of the ground: " + name, "%.3f" % most)
		ok(least < -0.08, "and reach down into it: " + name, "%.3f" % least)
		ok(foot.plants_at.weed.size() + foot.plants_at.tuft.size() > 4, "something grows there: " + name)
		var S2 := RampLip.stones(LaneStone.Foot.new(ground), at, c, t, hw, 1.15, stops, ground, Color(0.85, 0.78, 0.65), free)
		ok(W == S2.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], "the same place gives the same stones: " + name)
		S.free()
		S2.free()
	var lo := 9.0
	var hi := -9.0
	for i in 41:
		var e := RampLip.edge(-1.4 + i * 0.07, hw, RampLip.phases(Vector2(3, 5)), [true, true])
		lo = minf(lo, e)
		hi = maxf(hi, e)
	ok(hi - lo > 0.15 and hi - lo < 0.9, "the end is no straight line", "%.2f" % (hi - lo))
