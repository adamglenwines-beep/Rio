extends RefCounted
## KA3 (27 Dec 2026): how high each lane lies along its length. A lane is level from side to side, at the height of the highest ground under it (so it
## never sinks into the hill), evened out over a few metres. It takes the height of a piazza or quay only where it joins it, and not where its side only
## brushes past: that gave accidental steps in the middle of a road (photo 21). Up to meets.json `level` it comes level to an edge by itself; where it lies
## higher over a piazza that has no steps of its own, it has steps right before the edge. Quays keep their own flights.
## Sums only. Numbers: data/meets.json. Used by preload; asked by PlotField._lane_heights().

const Meets := preload("res://scripts/meets.gd")


## A = the record (its first half is asked). feet = the ramps' feet that lanes are led to (RampTool.lane_feet).
## {"ys": the lanes' heights before they come up to a ramp's foot, "tilt": lane -> metres up for each metre towards its normal, "gates": what was done at each edge}
static func find(f: PlotField, A: Meets, feet: Array) -> Dictionary:
	var C: Dictionary = Meets.cfg
	var ys_all := []
	var tilt := {}
	var gates := []
	for li in A.lines.size():
		ys_all.append(_own(f, A, li, feet))
	var flights := {}                                          # a piazza -> its flights, by place only (see PlotField.pad_flight_places)
	for c in A.comings():                                      # what holds at each edge
		gates.append(_gate(f, A, ys_all, flights, c))
	for g in gates:
		_come(f, ys_all, A, g)
	var slid := {}                                             # short lanes that go on down on the paving they come to
	for li in A.lines.size():                            # where lanes meet, the joining lane takes the height of the lane it joins
		for at_end in [false, true]:
			var J := A.lane_under(li, at_end)
			if not J.is_empty():
				if _side_lane(f, ys_all, tilt, A, li, at_end, J[0], J[1]):
					slid[li] = true
	for g in gates:                                            # (that may have lifted it off an edge near by again)
		if not g.how in ["drop", "steps"] and not slid.has(g.li):
			var y: float = g.want if g.how != "foot" else float(g.flight[1])
			if absf(float(ys_all[g.li][g.i]) - y) > 0.02:
				_come(f, ys_all, A, g)
	for li in ys_all.size():
		if not slid.has(li):
			ys_all[li] = _no_low_step(f, A, ys_all[li], li, gates)
	return {"ys": ys_all, "tilt": tilt, "gates": gates, "slid": slid}


## One lane alone, the road that is being drawn: A = Meets.trial(), whose last lane it is; all others lie as they do (PlotField.lane_ys): {"ys", "tilt", "gates"}.
static func one(f: PlotField, A: Meets, feet: Array) -> Dictionary:
	var li: int = A.lines.size() - 1
	var all: Array = f.lane_ys + [_own(f, A, li, feet)]
	var tilt := {}
	var flights := {}
	var gates := A.comings().map(func(c): return _gate(f, A, all, flights, c))
	for g in gates:
		_come(f, all, A, g)
	var slid := false
	for at_end in [false, true]:
		var J := A.lane_under(li, at_end)
		if not J.is_empty():
			slid = _side_lane(f, all, tilt, A, li, at_end, J[0], J[1]) or slid
	for g in gates:
		if not g.how in ["drop", "steps"] and not slid:
			var y: float = g.want if g.how != "foot" else float(g.flight[1])
			if absf(float(all[li][g.i]) - y) > 0.02:
				_come(f, all, A, g)
	if not slid:
		all[li] = _no_low_step(f, A, all[li], li, gates)
	return {"ys": all[li], "tilt": tilt.get(li, PackedFloat32Array()), "gates": gates}


## What is done where a lane comes to an edge (c = one of Meets.comings()): "level", "foot" (of the piazza's own steps there), "steps" of its own, or "drop" (the quay's own flight stands on its side of the edge).
## O1: a road that heads on to a quay comes down by its own steps, in its own line, before the edge. It used to be half way down already when the quay's flight began, and that stands
## square to the quay: two flights, turned against each other wherever the road came in at a slant.
static func _gate(f: PlotField, A: Meets, all: Array, flights: Dictionary, c: Dictionary) -> Dictionary:
	var S: Dictionary = A.surf[c.on]
	var pts: PackedVector2Array = A.lines[c.li].pts
	var dh: float = all[c.li][c.i] - A.lane_y(c.on)
	var g := {"li": c.li, "i": c.i, "go": c.go, "on": c.on, "dh": dh, "how": "level", "want": A.lane_y(c.on)}
	if S.k == "piazza":
		if not flights.has(c.on):
			var tops: Array = S.tops if S.has("tops") else (f.pad_flight_places(S.s) if S.s.has("pad_y") else [])
			flights[c.on] = tops.map(func(t): return f.flight_down(S.y, t[0], t[1]))
		for st in flights[c.on]:
			if (st[2] as Vector2).distance_to(pts[c.i]) < 2.2:
				g.how = "foot"
				g["flight"] = st
	if g.how == "level" and absf(dh) > float(Meets.cfg.level):
		g.how = "steps" if S.k == "piazza" or not bool(A.lines[c.li].get("cart", false)) and dh < float(Quay.cfg.walk.most) and dh > -float(Quay.cfg.walk.below) else "drop"
	if g.how == "steps" and S.k == "quay":                     # level for as long as one side of it still lies before the edge
		var way := (pts[c.i] - pts[clampi(c.i + int(c.go) * 2, 0, pts.size() - 1)]).normalized()
		var slant := maxf(absf(way.dot(Meets._out_at(S.ring, pts[c.i]))), 0.05)
		g["flat"] = minf(f.plots.half_w * sqrt(1.0 - minf(slant * slant, 1.0)) / slant, float(Meets.cfg.opening_most) * 0.5) + float(Meets.cfg.quay_flat)
		if _no_room(f, A, all[c.li], g):
			g.how = "drop"
	return g


## O1: is there no room for steps of its own before a quay's edge? A road too short to come down in (a stub of 2 m from the street behind), or one that would be drawn down (or up) at a
## spot where another lane meets it: steps would tear the two apart.
static func _no_room(f: PlotField, A: Meets, ys: PackedFloat32Array, g: Dictionary) -> bool:
	var C: Dictionary = Meets.cfg
	var pts: PackedVector2Array = A.lines[g.li].pts
	var to := come_to(ys, pts, g.i, g.go, g.want, 0.5 if _steep(ys, pts, g.i, g.go, float(C.stairs_look)) else minf(float(C.stairs), 0.5), 0.0, g.flat, false)
	var long := 0.0
	var k0 := int(g.i)
	while k0 + int(g.go) >= 0 and k0 + int(g.go) < pts.size():
		long += pts[k0].distance_to(pts[k0 + int(g.go)])
		k0 += int(g.go)
	if long < float(g.flat) + absf(ys[k0] - float(g.want)) / 0.5 and long < float(C.quay_room):
		return true
	var moved := PackedVector2Array()
	var i := int(g.i)
	while i >= 0 and i < pts.size() and (absf(to[i] - ys[i]) > float(C.quay_moved) or i == int(g.i)):
		moved.append(pts[i])
		i += int(g.go)
	if moved.size() < 2:
		return false
	var near := f.plots.half_w * 2.0
	var box := Rect2(moved[0], Vector2.ZERO)
	for p in moved:
		box = box.expand(p)
	box = box.grow(near + 2.0)
	var from := A.lane_under(g.li, int(g.go) > 0)              # (the street it comes from does not count: its end there takes that one's height, _side_lane)
	for o in A.lines.size():
		if o == int(g.li) or not from.is_empty() and o == int(from[0]):
			continue
		var P: PackedVector2Array = A.lines[o].pts
		for k in P.size() - 1:
			if box.has_point(P[k]) or box.has_point(P[k + 1]):
				for j in moved.size() - 1:
					var q := Geometry2D.get_closest_points_between_segments(moved[j], moved[j + 1], P[k], P[k + 1])
					if q[0].distance_to(q[1]) < near:
						return true
	return false


## A lane by itself: the hill's height under it, a paving's where it lies on that.
static func _own(f: PlotField, A: Meets, li: int, feet: Array) -> PackedFloat32Array:
	var C: Dictionary = Meets.cfg
	var L: Dictionary = A.lines[li]
	var pts: PackedVector2Array = L.pts
	var n := pts.size()
	var hw := f.plots.half_w
	var is_cart := bool(L.get("cart", false))                  # carts plan D1: a cart road rides the ground along its middle
	var led := false                                           # R2: one that is led to a ramp's foot runs beside the piazza at the ground's height
	for F in feet:
		led = led or not L.closed and n > 2 and minf(pts[0].distance_to(F[0]), pts[n - 1].distance_to(F[0])) < float(Ramps.cfg.open.led)
	var on := A.inside(li)
	var side := PackedInt32Array()                             # the piazza its middle or one of its edges lies on
	var raw := PackedFloat32Array()
	for i in n:
		var a := pts[i] - (L.nrm[i] as Vector2) * hw
		var b := pts[i] + (L.nrm[i] as Vector2) * hw
		var s := on[i]
		if s < 0 and not led and not is_cart:
			s = A.paving_at(a)
			if s < 0 or A.surf[s].k != "piazza":
				s = A.paving_at(b)
		side.append(s if s >= 0 and A.surf[s].k == "piazza" else -1)
		if on[i] >= 0:
			raw.append(A.lane_y(on[i]))
		elif is_cart:
			raw.append(PlotField.height_raw(pts[i].x, pts[i].y))
		else:
			raw.append(maxf(PlotField.height_raw(pts[i].x, pts[i].y), maxf(PlotField.height_raw(a.x, a.y), PlotField.height_raw(b.x, b.y))))
	var i0 := 0
	while i0 < n:
		var i1 := i0
		while i1 < n and side[i1] == side[i0]:
			i1 += 1
		if side[i0] >= 0:
			var long := 0.0
			for k in range(i0, mini(i1, n - 1)):
				long += pts[k].distance_to(pts[k + 1])
			var ends := false
			if not L.closed:
				ends = _run_to(pts, 0, i0) <= float(C.side_end) or _run_to(pts, i1 - 1, n - 1) <= float(C.side_end)
			elif i0 == 0 and side[n - 1] == side[0]:               # (a round lane: the stretch goes on over its first point)
				var k := n - 1
				while k > i1 and side[k] == side[0]:
					long += pts[k].distance_to(pts[k - 1])
					k -= 1
				if long >= float(C.side_long):
					for j in range(k + 1, n):
						raw[j] = maxf(raw[j], float(A.surf[side[0]].y)) if on[j] < 0 else raw[j]
			if long >= float(C.side_long) or ends:                 # joined along its side: level with it; else it only brushes past
				for k in range(i0, i1):
					if on[k] < 0:
						raw[k] = maxf(raw[k], float(A.surf[side[i0]].y))
		i0 = i1
	var ys := PackedFloat32Array()
	var reach := 5 if is_cart else 3
	for i in n:
		if on[i] >= 0:                                         # (on a paving it lies as that does)
			ys.append(raw[i])
			continue
		var sum := 0.0
		var cnt := 0
		for j in range(i - reach, i + reach + 1):
			var jj := posmod(j, n - 1) if L.closed else j
			if jj >= 0 and jj < n:
				sum += raw[jj]
				cnt += 1
		ys.append(sum / cnt)
	return ys


## No single low step in a lane: a rise of less than `low_step` all by itself is spread over the pieces beside it. Heights at a join, on a paving and at the lane's ends stay.
static func _no_low_step(f: PlotField, A: Meets, ys: PackedFloat32Array, li: int, gates: Array) -> PackedFloat32Array:
	var pts: PackedVector2Array = A.lines[li].pts
	var n := ys.size()
	if n < 4 or bool(A.lines[li].get("cart", false)):
		return ys
	var on := A.inside(li)
	var fast := PackedByteArray()                              # the points whose height is given
	fast.resize(n)
	fast[0] = 1
	fast[n - 1] = 1
	for i in n:
		if on[i] >= 0:
			fast[i] = 1
	for g in gates:
		if int(g.li) == li and g.how != "drop":
			fast[g.i] = 1
	var steep := func(i: int) -> bool: return absf(ys[i + 1] - ys[i]) > PlotField.STEP_GRADE * pts[i].distance_to(pts[i + 1])
	var i := 0
	while i < n - 1:
		if not steep.call(i):
			i += 1
			continue
		var to := i
		while to < n - 1 and steep.call(to):
			to += 1
		if absf(ys[to] - ys[i]) < float(Meets.cfg.low_step):
			var a := i
			var b := to
			for turn in 16:
				var long := 0.0
				for k in range(a, b):
					long += pts[k].distance_to(pts[k + 1])
				if absf(ys[b] - ys[a]) < (PlotField.STEP_GRADE - 0.004) * long:
					var s := 0.0
					var y0 := ys[a]
					var y1 := ys[b]
					for k in range(a + 1, b):
						s += pts[k].distance_to(pts[k - 1])
						ys[k] = lerpf(y0, y1, s / long)
					break
				var more := false
				if fast[a] == 0 and (a == 0 or not steep.call(a - 1)):
					a -= 1
					more = true
				if fast[b] == 0 and (b == n - 1 or not steep.call(b)):
					b += 1
					more = true
				if not more:
					break
		i = to
	return ys


static func _run_to(pts: PackedVector2Array, a: int, b: int) -> float:
	var s := 0.0
	for k in range(a, b):
		s += pts[k].distance_to(pts[k + 1])
		if s > 10.0:
			break
	return s


static func _come(f: PlotField, all: Array, A: Meets, g: Dictionary) -> void:
	var C: Dictionary = Meets.cfg
	var pts: PackedVector2Array = A.lines[g.li].pts
	match str(g.how):
		"level":
			all[g.li] = come_to(all[g.li], pts, g.i, g.go, g.want, float(C.grade), float(C.grade_more), 0.0, true)
		"steps":
			var ys: PackedFloat32Array = (all[g.li] as PackedFloat32Array).duplicate()
			var i: int = g.i
			var up := ys[i]
			var grade := minf(float(C.stairs), 0.5)
			if A.surf[g.on].k == "quay":                                # O1: all of it before the edge, down to the deck: nothing is left for a flight of the quay's own
				up = g.want
				grade = 0.5 if _steep(ys, pts, i, g.go, float(C.stairs_look)) else grade
			elif _steep(ys, pts, i, g.go, float(C.stairs_look)):          # it is steps there by itself: there is no room for more before the edge (and houses stand beside them), so they go on down on to the piazza
				var on := A.inside(g.li)
				var most := 0.5
				var s := 0.0
				var k := i - int(g.go)
				var y := up
				while k >= 0 and k < ys.size() and on[k] == int(g.on) and s < float(C.stairs_in):
					s += pts[k].distance_to(pts[k + int(g.go)])
					y = move_toward(up, g.want, s * most)
					ys[k] = y
					if is_equal_approx(y, g.want):
						break
					k -= int(g.go)
				if absf(y - float(g.want)) > 0.02:                         # (what is left of the drop has to go before it all the same)
					var less := y - float(g.want)
					k = i - int(g.go)
					while k >= 0 and k < ys.size() and on[k] == int(g.on):
						ys[k] = move_toward(ys[k], g.want, absf(less))
						k -= int(g.go)
					up -= less
				grade = most
			else:
				up = g.want
			all[g.li] = come_to(ys, pts, i, g.go, up, grade, 0.0, float(g.get("flat", C.stairs_flat)) if up == float(g.want) else 0.0, false)
		"foot":                                                    # the piazza's own steps stand there: the lane begins at their foot
			var st: Array = g.flight
			var long := int(st[4]) * float(Levelling.cfg.step_tread)
			var ys: PackedFloat32Array = (all[g.li] as PackedFloat32Array).duplicate()
			var i: int = g.i
			while i >= 0 and i < pts.size() and (pts[i] - (st[2] as Vector2)).dot(st[3]) < long and pts[i].distance_to(st[2]) < long + 2.0:
				ys[i] = st[1]
				i += int(g.go)
			all[g.li] = ys if i < 0 or i >= pts.size() else come_to(ys, pts, i, g.go, st[1], float(C.grade), float(C.grade_more), 0.0, true)


## Does a lane go up or down like steps by itself over the `far` metres from its point i on?
static func _steep(ys: PackedFloat32Array, pts: PackedVector2Array, i: int, go: int, far: float) -> bool:
	var s := 0.0
	var k := i
	while s < far and k + go >= 0 and k + go < ys.size():
		s += pts[k].distance_to(pts[k + go])
		k += go
	return s > 0.5 and absf(ys[k] - ys[i]) > PlotField.STEP_GRADE * s


## The heights ys, but from point i (which gets the height `want`) on outwards no steeper than `most` (or than `more` over what it is by itself), until it is
## back at its own height. flat = so many metres stay level first. even = rounded off afterwards.
static func come_to(ys: PackedFloat32Array, pts: PackedVector2Array, i: int, go: int, want: float, most: float, more: float, flat: float, even: bool) -> PackedFloat32Array:
	var own := ys
	var n := ys.size()
	var out := ys.duplicate()
	var y := want
	var s := 0.0
	out[i] = want
	var last := i
	var k := i + go
	while k >= 0 and k < n:
		var d := pts[k].distance_to(pts[k - go])
		s += d
		if s > flat:
			var by := absf(own[k] - own[k - go])
			var lim := by + more * d                                # (one that is a slope by itself does not become steps by this)
			if by <= PlotField.STEP_GRADE * d:
				lim = minf(lim, (PlotField.STEP_GRADE - 0.01) * d)
			y = clampf(own[k], y - maxf(most * d, lim), y + maxf(most * d, lim))
		out[k] = y
		last = k
		if s > flat and is_equal_approx(y, own[k]):
			break
		k += go
	if even:
		for turn in 2:
			var sharp := out.duplicate()
			for j in range(maxi(1, mini(i + go, last) - 1), mini(n - 1, maxi(i + go, last) + 2)):
				if j != i and signi(j - i) == go:
					out[j] = sharp[j - 1] * 0.25 + sharp[j] * 0.5 + sharp[j + 1] * 0.25
	return out


## Lane li's end lies on lane lj (near its point k): from lj's edge on it takes lj's height there, aslant as lj lies; further out it goes back to its own. True: it was too short to come down before the paving it leads to, and goes on down on that.
static func _side_lane(f: PlotField, all: Array, tilt: Dictionary, A: Meets, li: int, at_end: bool, lj: int, k: int) -> bool:
	var on := A.inside(li)
	var C: Dictionary = Meets.cfg
	var L: Dictionary = A.lines[li]
	var pts: PackedVector2Array = L.pts
	var M: Dictionary = A.lines[lj]
	var hw := f.plots.half_w
	var n := pts.size()
	var ys: PackedFloat32Array = (all[li] as PackedFloat32Array).duplicate()
	var T: PackedFloat32Array = tilt.get(li, PackedFloat32Array())
	T.resize(n)
	var i := n - 1 if at_end else 0
	var go := -1 if at_end else 1
	var last := i                                              # its last point that lies on the other lane
	var most := hw / sin(deg_to_rad(float(C.slant)))           # (one that comes in at a sharp angle runs beside it for long: only so far)
	var held := 0.0
	var end_on: bool = not M.closed and (k < 3 or k > (M.pts as PackedVector2Array).size() - 4)      # (end to end: neither has an edge there to come up to)
	while not end_on and i >= 0 and i < n and i != (0 if at_end else n - 1):
		if i != last:
			held += pts[i].distance_to(pts[last])
		if held > most or float(_on_line(M, all[lj], pts[i], k)[0]) > hw + 0.05:
			break
		last = i
		i += go
	var a := _on_line(M, all[lj], pts[last] + (L.nrm[last] as Vector2) * hw, k)
	var b := _on_line(M, all[lj], pts[last] - (L.nrm[last] as Vector2) * hw, k)
	var lean := 0.0 if end_on else clampf((float(a[1]) - float(b[1])) / (2.0 * hw), -0.2, 0.2)
	var want := float(_on_line(M, all[lj], pts[last], k)[1])
	i = n - 1 if at_end else 0
	while i != last + go:
		ys[i] = _on_line(M, all[lj], pts[i], k)[1]
		T[i] = lean
		i += go
	var s := 0.0
	var long := maxf(float(C.side_lane) - _run_to(pts, mini(last, n - 1 if at_end else 0), maxi(last, n - 1 if at_end else 0)), float(C.tilt_out))
	var near := i                                              # KA3 piece 2: one that is on a paving after a few steps comes down (or up) to it evenly over what way there is, and not all at once at its edge
	while near >= 0 and near < n and on[near] < 0 and absi(near - last) < 9:
		near += go
	if near >= 0 and near < n and on[near] >= 0 and near != last and absf(want - ys[near]) <= float(C.level) + 0.05 and absf(want - ys[near]) > 0.02 and _run_to(pts, mini(last, near), maxi(last, near)) < absf(want - ys[near]) / float(C.grade):
		var foot := near - go if near - go != last else near
		var whole := _run_to(pts, mini(last, foot), maxi(last, foot))
		var need := absf(want - ys[near]) / (PlotField.STEP_GRADE - 0.005)
		var other := on[near]
		var foot0 := foot
		var goal := ys[near]
		while whole < need and foot + go >= 0 and foot + go < n and on[foot + go] == other:      # (too short for a slope: it goes on down on the paving, whose floor lies up against it on both sides, so that it does not become two steps there)
			foot += go
			whole += pts[foot].distance_to(pts[foot - go])
		if whole < need and last - go != (n - 1 if at_end else 0) and last != (n - 1 if at_end else 0):   # (and still: it begins that little inside the other lane's edge)
			last -= go
			i -= go
			whole += pts[last].distance_to(pts[last + go])
		while i != foot + go:
			s += pts[i].distance_to(pts[i - go])
			ys[i] = lerpf(want, goal, clampf(s / whole, 0.0, 1.0))
			T[i] = lean * maxf(0.0, 1.0 - s / whole)
			i += go
		all[li] = ys
		if absf(lean) > 0.005:
			tilt[li] = T
		return foot != foot0
	while i >= 0 and i < n:
		s += pts[i].distance_to(pts[i - go])
		var x := 1.0 - s / long
		if x <= 0.0 or (on[i] >= 0 and on[i - go] < 0 and absf(want - ys[i]) <= float(C.level)):          # (a short one that is on a paving before that, not much lower, lies as the paving does)
			break
		ys[i] = lerpf(ys[i], want, x * x * (3.0 - 2.0 * x))
		T[i] = lean * maxf(0.0, 1.0 - s / float(C.tilt_out))
		i += go
	all[li] = ys
	if absf(lean) > 0.005:
		tilt[li] = T
	return false


## How far p lies from a lane near its point k, and the lane's height there: [metres, height].
static func _on_line(M: Dictionary, ys: PackedFloat32Array, p: Vector2, k: int) -> Array:
	var pts: PackedVector2Array = M.pts
	var n := pts.size()
	var best := [INF, ys[k]]
	for q in range(k - 10, k + 10):
		var j := posmod(q, n - 1) if M.closed else q
		if j < 0 or j >= n - 1:
			continue
		var x := Geometry2D.get_closest_point_to_segment(p, pts[j], pts[j + 1])
		var d := x.distance_to(p)
		if d < best[0]:
			var u := x.distance_to(pts[j]) / maxf(0.0001, pts[j].distance_to(pts[j + 1]))
			best = [d, lerpf(ys[j], ys[j + 1], u)]
	return best
