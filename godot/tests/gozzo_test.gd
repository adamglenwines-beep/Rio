extends SceneTree
## Tests for the new gozzo and its crew (H1: scripts/rowing.gd, scripts/gozzo_new.gd, kit/props/gozzo). Run from the repo root:
##   godot --headless --path godot -s tests/gozzo_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	_files()
	_stroke()
	_trip()
	_boat()
	_swell()
	print("Gozzo tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _files() -> void:
	StoneRun.set_on("gozzo", true)
	GozzoNew.ready()
	var P := GozzoNew.parts
	ok((P.rower as Array).size() == 16 and (P.at as PackedFloat32Array).size() == 16, "sixteen moments of the stroke")
	for i in 15:
		ok(P.at[i] < P.at[i + 1], "the moments are in order (%d)" % i)
	ok(P.at.has(P.rest), "the moment he rests at is one of them")
	for t in ["gozzo_c", "gozzo_n", "gozzo_m", "child_c", "child_n"]:
		ok(ResourceLoader.exists("res://kit/props/gozzo/%s.webp" % t), "the picture %s is there" % t)
	for k in ["boat", "child", "oars_in", "sit"]:
		var lods: Array = RenderingServer.mesh_get_surface((P[k] as Mesh).get_rid(), 0).get("lods", [])
		ok(lods.size() >= 2 or DisplayServer.get_name() == "headless", "%s has lighter versions for far off" % k)


func _stroke() -> void:
	var P := GozzoNew.parts
	var H := GozzoNew._him                                    # (O3: he is bent by bones: row_bones.res; the oars are still a mesh for each moment)
	var rows := int(H.clips.stroke[1]) - 1
	var A := (H.mesh as ArrayMesh).surface_get_arrays(0)
	var skin := PackedInt32Array(range(A[Mesh.ARRAY_VERTEX].size()).filter(func(i): return A[Mesh.ARRAY_TEX_UV2][i].x == 4.0 and absf(A[Mesh.ARRAY_VERTEX][i].x) > 0.2 and A[Mesh.ARRAY_VERTEX][i].y < 1.0))
	var first := RopeMan.corners(H, 0, 0.0)
	var last := RopeMan.corners(H, 0, rows)
	var off := 0.0
	for i in first.size():
		off = maxf(off, first[i].distance_to(last[i]))
	ok(off < 0.002, "the stroke ends where it began (%.1f mm)" % (off * 1000.0))
	var worst := 0.0
	for k in 17:                                              # the hands on the handles, at each moment and halfway to the next; and sitting he comes to the oars
		var next: Array = P.hands[(k + 1) % 16] if k < 16 else P.hands[(P.at as PackedFloat32Array).find(P.rest)]
		for part: float in [0.0, 0.5, 1.0]:
			if k == 16 and part < 1.0:
				continue
			var till: float = P.at[k + 1] if k < 15 else 1.0 + P.at[0]
			var him := RopeMan.corners(H, 0, fposmod(lerpf(P.at[k], till, part), 1.0) * rows if k < 16 else float(H.clips.laid[0]) + 1.0, skin)
			for side in 2:
				var g0: Array = P.hands[mini(k, 15)][side][1]
				var g1: Array = next[side][1]
				var grip := Vector3(g0[0], g0[1], g0[2]).lerp(Vector3(g1[0], g1[1], g1[2]), part)
				var near := INF
				for v in him:
					near = minf(near, v.distance_to(grip))
				worst = maxf(worst, near)
	ok(worst < 0.035, "his hands stay on the oars (skin at most %.1f cm from the middle of the handle, which is 1.9 cm thick)" % (worst * 100.0))
	var hand := 0.0
	var blade := 0.0
	for k in 56:                                              # against the full stroke of 56 moments
		var mo := Rowing.moment(P.at, k / 56.0)
		for side in 2:
			for e in [0, 2]:
				var v := func(L: Array) -> Vector3: return Vector3(L[side][e][0], L[side][e][1], L[side][e][2])
				var d: float = (v.call(P.hands[int(mo.x)]) as Vector3).lerp(v.call(P.hands[(int(mo.x) + 1) % 16]), mo.y).distance_to(v.call(P.full[k]))
				if e == 0:
					hand = maxf(hand, d)
				else:
					blade = maxf(blade, d)
		var y: float = P.full[k][0][2][1]
		if k >= 4 and k <= 19:
			ok(y < 0.0, "the blades are in the water while he pulls (moment %d: %.2f m)" % [k, y])
		if k >= 27 and k <= 51:
			ok(y > 0.1, "and out of it while he comes forward (moment %d: %.2f m)" % [k, y])
	ok(hand < 0.02 and blade < 0.04, "sixteen moments, blended, are as good as fifty-six (hands off by %.1f cm at most, blades by %.1f)" % [hand * 100.0, blade * 100.0])


## A day of one boat, by the rules alone.
func _trip() -> void:
	Trades.ready()
	Rowing.ready()
	var S: Dictionary = Trades.cfg.boats.sail
	var O: Dictionary = Rowing.cfg.oars
	var K: Dictionary = Rowing.cfg.stroke
	for speed: float in [1.0, 4.0, 10.0]:
		var r := Rowing.new(7, 0.7)
		var home := Vector2.ZERO
		var spot := Vector2(0, 55)
		var last := home
		var dt := 1.0 / 60.0
		var turned := 0.0
		var rowed := 0.0
		var quick := 0.0
		var idle := 0.0
		var jump := 0.0
		var states := {}
		var secs := 0.0
		while secs < 210.0:
			var w := BoatRoutes.at(secs / 210.0, home, 0.0, spot, S, secs)
			var st := str(w.state)
			var d: Vector2 = (w.at as Vector2) - last
			last = w.at
			if st == "moored":
				r.ashore()
				ok(not r.aboard and r.out == 0.0 and r.surge() == 0.0, "at rest nobody is aboard and the oars lie in the boat")
			else:
				var was := r.phase
				var was_out := r.out
				r.go(st, d.length(), (w.at as Vector2).distance_to(home), dt)
				if not states.has(st) and st == "out":
					ok(r.out < 0.05, "he puts out with the oars laid in")
				var step := fposmod(r.phase - was, 1.0)
				quick = maxf(quick, step / dt)
				jump = maxf(jump, absf(r.out - was_out) - d.length() / float(O.within))
				if r.rows:
					turned += step
					rowed += d.length()
					ok(r.out == 1.0, "nobody rows with the oars laid in")
				if st == "fishing" and secs / 210.0 > float(S.out_to) + 0.05 * speed:
					idle += step
				ok(r.aboard, "he is aboard while the boat is out")
			states[st] = true
			secs += dt * speed
		ok(quick <= 1.0 / float(K.fastest) + 0.001, "game speed %d: never quicker than he can (a stroke in %.2f s)" % [int(speed), 1.0 / maxf(quick, 0.001)])
		ok(idle == 0.0, "game speed %d: he sits still while it fishes" % int(speed))
		ok(jump <= dt / float(O.seconds) + 0.001, "the oars go out and in without a jump")
		if speed == 1.0:
			ok(turned > 10.0 and rowed / turned > 2.0 and rowed / turned < 6.0, "at normal speed %.1f strokes, %.1f m each" % [turned, rowed / turned])
	var r2 := Rowing.new(7, 0.7)
	var r3 := Rowing.new(8, 0.7)
	r2.go("out", 0.02, 20.0, 0.0)
	r3.go("out", 0.02, 20.0, 0.0)
	ok(r2.rows and absf(r2.phase - r3.phase) > 0.02 and r2.metres != r3.metres, "two boats do not row in step")
	var ph := r2.phase
	r2.go("out", 0.0, 20.0, 0.0)
	ok(r2.phase == ph, "while the game is paused he does not move")
	r2.go("out", -0.03, 20.0, 1.0 / 60.0)
	ok(fposmod(r2.phase - ph, 1.0) > 0.5, "astern, the stroke runs backwards")
	ok(Rowing.moment(PackedFloat32Array([0.1, 0.5]), 0.05).x == 1.0 and is_equal_approx(Rowing.moment(PackedFloat32Array([0.1, 0.5]), 0.8).y, 0.5), "the last moment runs into the first")


func _boat() -> void:
	PropKit.ready()
	var holder := Node3D.new()
	var b := PropKit.add(holder, "gozzo", Vector3.ZERO, 0.0, "Afloat", {"HullPaint": Color.RED})
	var g := GozzoNew.board(b, 42)
	var seen := func() -> Array: return [g.man.visible, g.child.visible, g.laid.visible]
	ok(seen.call() == [false, false, true], "a boat at rest is empty, its oars laid inside")
	g.sail("out", Vector2(0, 1), 0.0, Vector2.ZERO, 0.02)
	ok(seen.call() == [true, true, false], "out: one man, one child, and the oars are his")
	g.sail("moored", Vector2.ZERO, 0.0, Vector2.ZERO, 0.02)
	ok(seen.call() == [false, false, true], "home again: empty")
	ok(b.find_children("Man*", "MeshInstance3D", true, false).size() == 1 and b.find_children("Child*", "MeshInstance3D", true, false).size() == 1, "one crew to a boat")
	var new_hull := Sea.hull_shape(b)
	StoneRun.set_on("gozzo", false)
	var o := PropKit.add(holder, "gozzo", Vector3.ZERO, 0.0, "Afloat")
	ok(GozzoNew.board(o, 42) == null and not o.has_meta("crew") and o.scene_file_path.ends_with("gozzo.glb"), "switched off: the old boat, with nobody in it")
	StoneRun.set_on("gozzo", true)
	var old_hull := Sea.hull_shape(o)
	var worst := 0.0
	for i in (new_hull.half as PackedFloat32Array).size():
		if absf(float(i % 64) / 31.5 - 1.0) < 0.95:
			worst = maxf(worst, absf(new_hull.half[i] - old_hull.half[i]))
	ok(absf(float(new_hull.reach) - float(old_hull.reach)) < 0.05 and worst < 0.06, "the sea is kept out of the same shape as before (%.1f cm at most between them)" % (worst * 100.0))
	holder.free()


class Slope extends Sea:                   # a sea that rises 10 cm a metre towards +x and goes nowhere
	func height_at(p: Vector2, _t := -1.0, _drawn := true) -> float:
		return p.x * 0.1


## In a swell the blades meet the water that is there, and a rope's far end stays where it is tied.
func _swell() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var b := PropKit.add(holder, "gozzo", Vector3.ZERO, 0.0, "Afloat")
	var g := GozzoNew.board(b, 42)
	var sea := Slope.new()
	g.dip(sea, Vector3(0, 5, 5))
	ok(g._dip == Vector2.ZERO, "nobody aboard: nothing to dip")
	g.rowing.aboard = true
	g.rowing.out = 1.0
	for k in 20:
		g.rowing.phase = k / 20.0
		g._show()
		g.dip(sea, Vector3(0, 5, 5))
		ok(absf(g._dip.x - 0.37) < 0.02 and absf(g._dip.y + 0.37) < 0.02, "the blade on the high side is lifted, the other let down (%s at %.2f)" % [str(g._dip), k / 20.0])
	b.position.y = 5.0
	g.dip(sea, Vector3(0, 5, 5))
	ok(absf(g._dip.x) <= float(Rowing.cfg.oars.dip) and absf(g._dip.y) <= float(Rowing.cfg.oars.dip), "never further than an oar may turn")
	b.position.y = 0.0
	g.dip(sea, Vector3(0, 500, 0))
	ok(g._dip == Vector2.ZERO, "far from the eye it is left alone")
	holder.free()
	sea.free()
	var hm := Mooring.new(null)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGB_FLOAT)
	HarbourMaster.ready()
	var inv := Transform3D(Basis(Vector3.UP, 0.7), Vector3(10, 0, 20)).affine_inverse()
	var tied := Vector3(14, 1.3, 23)
	var a := Vector3(0, 0.95, 3.3)
	hm._rope(st, a, inv, tied, 1.0)
	var arr := st.commit_to_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var c0: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM0]
	var c1: PackedFloat32Array = arr[Mesh.ARRAY_CUSTOM1]
	var far := inv * tied
	var good := v.size() > 0
	for i in v.size():
		var w := c0[i * 4 + 3]
		good = good and Vector3(c0[i * 4], c0[i * 4 + 1], c0[i * 4 + 2]).distance_to(far) < 0.001 and Vector3(c1[i * 3], c1[i * 3 + 1], c1[i * 3 + 2]).distance_to(tied) < 0.001
		if w <= 0.0:
			good = good and v[i].distance_to(a) < 0.03
		if w >= 1.0:
			good = good and v[i].distance_to(far) < 0.03
	ok(good, "the rope's near end hangs on the boat, its far end where it is tied")
