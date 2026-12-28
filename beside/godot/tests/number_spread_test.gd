extends SceneTree
## X4 (25 Dec 2026): the numbers over places, boats and carriers never cover each other, and never jump (scripts/number_spread.gd).
##   godot --headless --path godot -s tests/number_spread_test.gd
var n := 0
var bad := 0
var C: Dictionary


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


func num(id: String, x: float, y: float) -> Dictionary:
	return {"id": id, "x": x, "y": y, "w": 90.0, "h": 42.0}


func _init() -> void:
	Track.ready()
	C = Track.cfg.clear.numbers
	var S := float(C.soft)
	var A := float(C.apart)
	# one that has room stays; one that would cover another goes up
	var up := NumberSpread.places([num("a", 100, 300), num("b", 400, 300)], A, S)
	ok(up.a == 0.0 and up.b == 0.0, "two numbers far apart stay where they are")
	up = NumberSpread.places([num("a", 100, 300), num("b", 120, 290)], A, S)
	ok(up.a == 0.0 and absf(float(up.b) - (42.0 + A - 10.0)) < 0.01, "the upper one of two moves up, just enough (%s)" % str(up))
	up = NumberSpread.places([num("a", 100, 300), num("b", 120, 100)], A, S)
	ok(up.a == 0.0 and up.b == 0.0, "one far above another stays")
	# a crowd: a hundred towns of thirty numbers
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var worst := 0
	var most := 0.0
	for k in 100:
		var list := []
		for i in 30:
			list.append(num("n%d" % i, r.randf_range(0, 900), r.randf_range(0, 500)))
		up = NumberSpread.places(list, A, S)
		worst = maxi(worst, NumberSpread.covered(list, up))
		for id in up:
			most = maxf(most, up[id])
			if float(up[id]) < 0.0:
				worst += 100
	ok(worst == 0, "thirty numbers on a small screen, a hundred times: none covers another, none goes down (%d)" % worst)
	# two carriers pass each other, at 30 and at 10 pictures a second, at 1x and 10x: no jump, and nothing covered
	for fps in [30.0, 10.0]:
		for speed in [1.0, 10.0]:
			var sp := NumberSpread.new()
			var had := {}
			var jump := 0.0
			var cover := 0
			var steps := int(16.0 / speed * fps)
			for i in steps:
				var u := float(i) / steps
				var list := [num("go", lerpf(200, 600, u), 300.0 + 6.0 * sin(u * 9.0)), num("come", lerpf(600, 200, u), 300.0 - 6.0 * sin(u * 9.0)), num("place", 400, 330)]
				var now := sp.step(list, 1.0 / fps, C)
				cover += NumberSpread.covered(list, now)
				for id in now:
					if had.has(id):
						jump = maxf(jump, absf(float(now[id]) - float(had[id])))
				had = now.duplicate()
			var limit := {30.0: {1.0: 9.0, 10.0: 40.0}, 10.0: {1.0: 25.0, 10.0: 75.0}}
			ok(jump <= limit[fps][speed], "two carriers pass at %d pictures a second and %dx: the furthest a number moves up or down in one picture is %.1f pixels" % [fps, speed, jump])
			if speed == 1.0:
				ok(cover <= int(fps * 0.4), "and they cover each other in %d of %d pictures" % [cover, steps])
	# standing still, nothing moves
	var st := NumberSpread.new()
	var still := [num("a", 100, 300), num("b", 120, 299), num("c", 110, 301)]
	for i in 90:
		st.step(still, 0.033, C)
	var a := st.ups.duplicate()
	st.step(still, 0.033, C)
	ok(a.keys().all(func(id): return absf(float(a[id]) - float(st.ups[id])) < 0.05), "with nothing moving the numbers stand still")
	ok(NumberSpread.covered(still, st.ups) == 0, "and three on one spot stand above each other")
	# stubborn: two that change height a little against each other keep their order
	var flips := 0
	var was := ""
	for i in 60:
		var list := [num("a", 100, 300 + 8.0 * sin(i * 0.7)), num("b", 110, 300 - 8.0 * sin(i * 0.7))]
		st.step(list, 0.033, C)
		var low := "a" if float(list[0].y) - float(st.ups.a) > float(list[1].y) - float(st.ups.b) else "b"
		flips += 1 if was != "" and low != was else 0
		was = low
	ok(flips <= 1, "two that bob up and down past each other do not keep changing places (%d times)" % flips)
	# the whole picture going up or down (the camera tilts) moves none against another
	var tilt := NumberSpread.new()
	var pair := [num("a", 100, 300), num("b", 130, 292), num("c", 160, 310)]
	for i in 40:
		tilt.step(pair, 0.033, C)
	var b0 := tilt.ups.duplicate()
	for i in 40:
		for q in pair:
			q.y -= 7.0
		tilt.step(pair, 0.033, C)
	ok(b0.keys().all(func(id): return absf(float(b0[id]) - float(tilt.ups[id])) < 0.5), "with the camera tilting they keep their places over their own spots (%s, %s)" % [str(b0), str(tilt.ups)])
	# the camera zooms out, slowly and quickly, over a crowd: nobody lies over another on the way
	for secs in [4.0, 1.0]:
		for fps in [30.0, 10.0]:
			var zoom := NumberSpread.new()
			r.seed = 5
			var spots := range(14).map(func(_i): return Vector2(r.randf_range(-400, 400), r.randf_range(-250, 250)))
			var over := 0
			for i in int(secs * fps):
				var k := lerpf(1.6, 0.35, float(i) / (secs * fps))
				var list := []
				for q in 14:
					list.append(num("n%d" % q, 800 + spots[q].x * k, 450 + spots[q].y * k))
				over += mini(1, NumberSpread.covered(list, zoom.step(list, 1.0 / fps, C)))
			ok(over <= int(fps * 0.1), "zooming out over 14 numbers in %.0f s at %d pictures a second: %d pictures with one over another" % [secs, fps, over])
	# the camera jumps to another view: at once every number stands clear
	var jump_to := NumberSpread.new()
	var worst_jump := 0
	for k in 30:
		var list := []
		for q in 12:
			list.append(num("n%d" % q, r.randf_range(300, 900), r.randf_range(200, 600)))
		worst_jump += NumberSpread.covered(list, jump_to.step(list, 0.033, C))
	ok(worst_jump == 0, "after a jump of the camera none covers another in the very first picture (%d)" % worst_jump)
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
