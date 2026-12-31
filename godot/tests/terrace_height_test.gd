extends SceneTree
## TH1: a height for each terrace wall: the rules (scripts/terraces.gd), on the real islands. godot --headless --path godot -s tests/terrace_height_test.gd
var fails := 0
var good := 0

func ok(what: String, yes: bool, more := "") -> void:
	if yes:
		good += 1
	else:
		fails += 1
		print("FAIL: %s %s" % [what, more])


func bare(p: Vector2) -> float:
	return PlotField.bare_height(p.x, p.y)


## A wall of about `long` metres round the height line nearest `at`.
func wall(at: Vector2, long: float, K := -1) -> Dictionary:
	var mid := Terraces.snap(at, K)
	if mid.is_empty():
		return {"ok": false, "why": "off"}
	var back := Terraces.run(mid, false, long * 0.5)
	var on := Terraces.run(mid, true, long * 0.5)
	return Terraces.Draft.new(back[-1], Callable(), mid.K).to(on[-1])


## Heights over a field of spots round a place.
func heights(at: Vector2, r := 30.0, step := 0.71) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(2.0 * r / step)
	for iz in n:
		for ix in n:
			out.append(PlotField.height(at.x - r + ix * step, at.y - r + iz * step))
	return out


func far_apart(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var d := 0.0
	for i in a.size():
		d = maxf(d, absf(a[i] - b[i]))
	return d


## The first place round `at` where a wall of `long` metres can be built at every height, and made of each height into each other.
func place(at: Vector2, long: float) -> Dictionary:
	for r in range(0, 90, 6):
		for k in (1 if r == 0 else 12):
			var P := wall(at + Vector2.from_angle(TAU * k / 12.0) * r, long)
			if not P.ok:
				continue
			var all := true
			for h in Terraces.heights():
				all = all and bool(Terraces.at_height(as_wall(P), h, Callable()).ok)
			if all:
				return P
	return {"ok": false}


func as_wall(P: Dictionary) -> Dictionary:
	var w := Terraces.shape(P)
	w.merge({"id": 99, "paid": int(P.stone), "crop": "", "built": 1.0})
	return w


func _init() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	Terraces.ready()
	Terraces.reset()
	ok("four heights, the normal one among them", Terraces.heights().size() == 4 and Terraces.H in Terraces.heights())
	var at := Vector2(84, 20)
	var P := place(at, 24.0)
	ok("a place where every height fits", P.ok)
	if not P.ok:
		_end()
		return
	var from: Vector2 = P.line[0]
	var mid := Terraces.at_length(P.line, Terraces.lengths(P.line), 0.5 * Terraces.lengths(P.line)[-1])
	var up := Terraces.grad(P.isle, mid).normalized()
	var bare0 := heights(mid)
	# ---- a new one at each height
	var stone := []
	var area := []
	for h in Terraces.heights():
		var s := Terraces.snap(from, P.K)
		var D := Terraces.Draft.new(s.at, Callable(), P.K, {}, null, h)
		var Q := D.to(P.line[-1])
		ok("%.1f m: a plan" % h, Q.ok and absf(float(Q.high) - h) < 0.001, str(Q.why))
		var w := Terraces.add(Q, {})
		stone.append(int(Q.stone))
		area.append(Terraces.area(w))
		ok("%.1f m: its top" % h, absf(Terraces.top_of(w) - Terraces.foot_of(w) - h) < 0.001)
		var y := PlotField.height(mid.x + up.x * 0.8, mid.y + up.y * 0.8)
		ok("%.1f m: the ground behind it is flat there" % h, absf(y - Terraces.top_of(w)) < 0.1, "%.2f, the top is %.2f" % [y, Terraces.top_of(w)])
		var kept = str_to_var(var_to_str(Terraces.to_save()))
		var was := heights(mid)
		Terraces.reset()
		ok("%.1f m: gone" % h, far_apart(heights(mid), bare0) < 0.001)
		Terraces.from_save(kept)
		ok("%.1f m: saved and loaded" % h, Terraces.walls.size() == 1 and absf(Terraces.high_of(Terraces.walls[0]) - h) < 0.001 and far_apart(heights(mid), was) < 0.001)
		Terraces.remove(Terraces.walls[0].id)
	ok("higher: more stone and more flat ground", stone[0] < stone[1] and stone[1] < stone[2] and stone[2] < stone[3] and area[0] < area[1] and area[1] < area[2] and area[2] < area[3], "%s %s" % [stone, area])
	print("Heights: %d m of wall at %s m: %s stone, %s m2" % [roundi(P.long), Terraces.heights(), stone, area.map(func(a): return roundi(a))])
	# ---- higher and lower again
	stone = Terraces.heights().map(func(h): return Terraces.stone_for(P.long, h))
	Fertility.everywhere = true
	var w := Terraces.add(P, {"paid": int(P.stone), "crop": "vines"})
	var id := int(w.id)
	var before := heights(mid)
	var flat := Terraces.area(w)
	var up_plan := Terraces.at_height(w, 3.2, Callable())
	ok("higher costs only the stone more", int(up_plan.stone) == stone[2] - stone[1] and int(up_plan.less) == 0, "%s" % [up_plan.stone])
	var n := Terraces.begin_again(w, up_plan, {"laying": {}, "paid": int(up_plan.stone)})
	ok("the old one stays while it is made higher", Terraces.walls.size() == 2 and not Terraces.workable(n) and Terraces.workable(w) and far_apart(heights(mid), before) < 0.001)
	ok("... and is known", is_same(Terraces.new_of(w), n) and is_same(Terraces.old_of(n), w))
	var last := PlotField.height(mid.x + up.x * 0.8, mid.y + up.y * 0.8)
	var rising := true
	for k in 10:
		Terraces.grow(n, 0.1 * (k + 1))
		var y := PlotField.height(mid.x + up.x * 0.8, mid.y + up.y * 0.8)
		rising = rising and y >= last - 0.002
		last = y
	ok("the ground only rises meanwhile", rising)
	# ---- half way: the new height on one side, the old one on the other; the same after a save, and after a look at what another wall would be
	Terraces.grow(n, 0.5)
	var half := heights(mid)
	var acc := Terraces.lengths(P.line)
	var ys := []
	for part in [0.25, 0.75]:
		var q := Terraces.at_length(P.line, acc, acc[-1] * part)
		q += Terraces.grad(P.isle, q).normalized() * 0.8
		ys.append(PlotField.height(q.x, q.y) - Terraces.foot_of(w))
	ok("half way: one side high, the other as it was", absf(maxf(ys[0], ys[1]) - 3.2) < 0.1 and absf(minf(ys[0], ys[1]) - 2.4) < 0.1, str(ys))
	Terraces.as_if({"isle": P.isle, "K": P.K, "high": 1.6, "line": P.line}, w, func(_w): pass)
	ok("a look at another height leaves the ground alone", far_apart(heights(mid), half) < 0.001)
	var above_ := wall(mid + up * 12.0, 12.0, P.K + 2)
	print("Heights: another two lines up: ", above_.ok, " ", above_.why)
	if above_.ok:
		Terraces.as_if(above_, {}, func(_w): pass)
		ok("... and so does a look at another wall", far_apart(heights(mid), half) < 0.001)
	var kept = str_to_var(var_to_str(Terraces.to_save()))
	Terraces.reset()
	Terraces.from_save(kept)
	ok("saved in the middle of it", Terraces.walls.size() == 2 and not Terraces.old_of(Terraces.walls[1]).is_empty() and far_apart(heights(mid), half) < 0.001, "%d %s %.3f" % [Terraces.walls.size(), Terraces.walls[-1].get("instead"), far_apart(heights(mid), half)])
	Terraces.grow(Terraces.walls[1], 0.52)
	var q2 := Terraces.at_length(P.line, acc, acc[-1] * 0.75)
	q2 += Terraces.grad(P.isle, q2).normalized() * 0.8
	ok("... and it goes on from there", absf(PlotField.height(q2.x, q2.y) - Terraces.foot_of(w) - ys[1]) < 0.01, "%.2f" % (PlotField.height(q2.x, q2.y) - Terraces.foot_of(w)))
	Terraces.finish(Terraces.walls[1])
	w = Terraces.walls[0]
	ok("finished: one wall, with the old one's number and crop", Terraces.walls.size() == 1 and int(w.id) == id and str(w.crop) == "vines" and absf(Terraces.high_of(w) - 3.2) < 0.001)
	ok("... paid for in full", int(w.paid) == stone[2], str(w.paid))
	var down := Terraces.at_height(w, 1.6, Callable())
	ok("lower costs nothing, and the part that goes is known", int(down.stone) == 0 and int(down.less) == stone[2] - stone[0], "%s %s" % [down.stone, down.less])
	Terraces.finish(Terraces.begin_again(w, down, {"laying": {}, "less": int(down.less)}))
	w = Terraces.walls[0]
	ok("lower", Terraces.walls.size() == 1 and absf(Terraces.high_of(w) - 1.6) < 0.001 and int(w.paid) == stone[0] and Terraces.area(w) < flat, "%s" % [w.paid])
	var back := Terraces.at_height(w, 2.4, Callable())
	Terraces.finish(Terraces.begin_again(w, back, {"laying": {}}))
	ok("back to 2.4 m: the ground is as it was", far_apart(heights(mid), before) < 0.02, "%.3f" % far_apart(heights(mid), before))
	# ---- one above the other: a higher wall below may not reach the one above
	w = Terraces.walls[0]
	var above := {}
	for o in 9:
		var q := Terraces.snap(Terraces.at_length(P.line, Terraces.lengths(P.line), 2.0 + o * 2.0), P.K + 1)
		if q.is_empty():
			continue
		var A := Terraces.Draft.new(q.at, Callable(), P.K + 1).along(0, 10.0)
		if A.ok:
			above = Terraces.add(A, {})
			break
	ok("one above it", not above.is_empty())
	if not above.is_empty():
		var no := Terraces.at_height(w, 3.2, Callable())
		ok("then the lower one cannot be made higher", not no.ok and str(no.why) == "wall", str(no.why))
		ok("but lower it can", Terraces.at_height(w, 1.6, Callable()).ok)
		ok("and the upper one higher", Terraces.at_height(above, 3.2, Callable()).ok or Terraces.at_height(above, 3.2, Callable()).why in ["steep", "deep"])
	# ---- something in the way
	var stop := func(p: Vector2, _r := 0.0) -> String: return "house" if p.distance_to(mid + up * 9.0) < 3.0 else ""
	Terraces.reset()
	w = Terraces.add(P, {"paid": int(P.stone)})
	var hit := Terraces.at_height(w, 3.2, stop)
	print("Heights: with a house 9 m behind the wall: %s %s" % [hit.ok, hit.why])
	_end()


func _end() -> void:
	print("Heights: %d checks, %d failed" % [good + fails, fails])
	quit(1 if fails > 0 else 0)
