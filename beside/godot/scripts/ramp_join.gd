class_name RampJoin
extends RefCounted
## W2 (stone and quay run, 23 Dec 2026): the stone way from the top of a boat ramp to the piazza or lane behind it. Rules
## only: finds whether it can be built and gives its middle line, its heights and its steps; plot_field.gd draws it, and the
## walking rules take it as a short lane. Numbers in data/harbour.json slipway.join.

static func cfg() -> Dictionary:
	return PlotField.harbour_cfg().slipway.join


## A way from the ramp's top at `at` (dir = out to sea, deck = its height). targets: [{"kind", "at" (on the edge), "in" (the
## way in, unit), "y"}]. ground(Vector2) -> height; blocked(Vector2) -> true where a house or building stands.
## {} = none can be built; else {"kind", "line", "ys", "from_step" (its first point that is steps, or -1), "end": the target}
## flat (KA5) = so many metres behind the ramp's top stay level if that can be done (the answer says it: "flat"), for its winch; only_flat = nothing else will do.
## half = half its width, if not the ramp's; inside = metres of it that lie on a quay's paving, and do not count to how far it may reach.
static func find(at: Vector2, dir: Vector2, deck: float, targets: Array, ground: Callable, blocked: Callable, half := -1.0, inside := 0.0, flat := 0.0, only_flat := false) -> Dictionary:
	var C := cfg()
	var order := []
	for t in targets:
		var to: Vector2 = (t.at as Vector2) - at
		var d := to.length()
		if d > float(C.within) + inside or d < 0.8 or to.dot(-dir) < 0.35 * d:
			continue
		var turn := rad_to_deg(absf((-dir).angle_to(t["in"])))
		if turn > float(C.bend):
			continue
		order.append([d + turn / 25.0 + rad_to_deg(absf((-dir).angle_to(to))) / 30.0, t])
	order.sort_custom(func(a, b): return a[0] < b[0])
	for level: float in ([0.0] if flat <= 0.4 else [flat] if only_flat else [flat, 0.0]):
		for i in mini(order.size(), 14):
			var r := way(at, dir, deck, order[i][1], ground, blocked, half, maxf(level, 0.4))
			if not r.is_empty():
				if flat > 0.4:
					r["flat"] = maxf(level, 0.4)
				return r
	return {}


static func way(at: Vector2, dir: Vector2, deck: float, t: Dictionary, ground: Callable, blocked: Callable, wide := -1.0, flat := 0.4) -> Dictionary:
	var C := cfg()
	var half := wide if wide > 0.0 else float(C.half)
	var a := at + dir * float(C.start)
	var b: Vector2 = t.at
	var pull := a.distance_to(b) * 0.36
	var rough := PackedVector2Array()
	for k in 25:
		rough.append(a.bezier_interpolate(a - dir * pull, b - (t["in"] as Vector2) * pull, b, k / 24.0))
	var line := even(rough, 0.3)
	var n := line.size()
	var cum := PackedFloat32Array([0.0])
	for i in range(1, n):
		cum.append(cum[i - 1] + line[i].distance_to(line[i - 1]))
	var long := cum[n - 1]
	var level := float(C.start) + flat                         # level to a little behind the ramp's top (KA5: or as far as its winch needs)
	var y1 := float(t.y)
	var climbs := maxf(float(C.slope), float(C.rise_most) / float(C.tread_least))   # D3: the steepest it can climb: what cannot be done with that is not tried
	if absf(y1 - deck) > maxf(0.0, long - level) * climbs + float(C.slope) * 0.3 + 0.03:
		return {}
	var ends := {}
	var edges := []                                            # (KA5: its two sides at the point before)
	for i in n:
		var side := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
		if flat > 0.4:                                         # KA5: no bend so tight that a side folds back on itself: the wall there would have a hole
			var now := [line[i] + side * half, line[i] - side * half]
			if i > 0 and (((now[0] as Vector2) - edges[0]).dot(line[i] - line[i - 1]) < 0.0 or ((now[1] as Vector2) - edges[1]).dot(line[i] - line[i - 1]) < 0.0):
				return {}
			edges = now
		var up := -INF
		for q: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var p := line[i] + side * half * q
			if cum[i] < long - 0.35 and bool(blocked.call(p + side * float(C.clear) * q)):
				return {}
			if cum[i] < long - 0.7:                                # (at the end the piazza's own wall or the lane stands)
				up = maxf(up, float(ground.call(p)))
		ends[i] = up + 0.02
		if ends[i] > minf(maxf(deck, y1) + float(C.rise_most), deck + maxf(0.0, cum[i] - level) * climbs + float(C.slope) * 0.3) + float(C.bury) + 0.01:   # (nor land higher than that)
			return {}
	for squeeze in 2:
		var rise := float(C.step_rise) if squeeze == 0 else float(C.rise_most)
		var tread := float(C.step_tread) if squeeze == 0 else float(C.tread_least)
		for steps in 40:
			var run := steps * tread
			var free := long - run - level                         # what is left for the cobbles, before and after the steps
			if free < 0.0:
				break
			var climb := y1 - deck - signf(y1 - deck) * steps * rise
			if climb * (y1 - deck) < 0.0 and absf(climb) > rise * 0.6:
				break
			if absf(climb) > 0.03 and absf(climb) / maxf(0.3, free) > float(C.slope):
				continue
			var each := (y1 - deck - climb) / maxi(1, steps)
			for o in range(0, (ceili(free / 0.4) if steps > 0 else 0) + 1):   # the steps as near the end as the ground allows
				var after := minf(free, o * 0.4)
				var from := long - run - after
				var y0 := deck + climb * (free - after) / maxf(0.01, free)
				var y2 := y0 + each * steps
				var ys := PackedFloat32Array()
				for i in n:
					var y := y1
					if cum[i] <= from + 0.001:
						y = lerpf(deck, y0, clampf((cum[i] - level) / maxf(0.01, from - level), 0.0, 1.0))
					elif cum[i] < from + run:
						y = lerpf(y0, y2, (cum[i] - from) / run)
					elif after > 0.01:
						y = lerpf(y2, y1, (cum[i] - from - run) / after)
					if ends[i] > y + float(C.bury):
						break
					ys.append(y)
				if ys.size() == n:
					return {"kind": t.kind, "line": line, "ys": ys, "steps": steps, "steps_from": from, "steps_to": from + run, "long": long, "y0": y0, "y2": y2, "end": t, "half": half}
	return {}


## Half the width of a way (a quay's is narrower than a ramp's).
static func half_of(r: Dictionary) -> float:
	return float(r.get("half", cfg().half))


## The same line with a point about every `step` metres.
static func even(p: PackedVector2Array, step: float) -> PackedVector2Array:
	var long := 0.0
	for i in range(1, p.size()):
		long += p[i].distance_to(p[i - 1])
	var n := maxi(2, roundi(long / step))
	var out := PackedVector2Array([p[0]])
	var want := long / n
	var got := 0.0
	for i in range(1, p.size()):
		var d := p[i].distance_to(p[i - 1])
		while got + d >= want * out.size() - 0.0001 and out.size() < n:
			out.append(p[i - 1].lerp(p[i], (want * out.size() - got) / d))
		got += d
	out.append(p[p.size() - 1])
	return out


## How far along a way (metres) and how far beside it a spot is, and the way's height there: [along, beside, height].
static func beside(r: Dictionary, p: Vector2) -> Array:
	var line: PackedVector2Array = r.line
	var ys: PackedFloat32Array = r.ys
	var best := [0.0, INF, 0.0]
	var s := 0.0
	for i in range(1, line.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, line[i - 1], line[i])
		var d := line[i].distance_to(line[i - 1])
		if q.distance_to(p) < best[1]:
			var u := q.distance_to(line[i - 1]) / maxf(d, 0.001)
			best = [s + u * d, q.distance_to(p), lerpf(ys[i - 1], ys[i], u)]
		s += d
	return best


## G1: the height somebody stands at there (b = what beside() said): where the way is steps, that of the tread, as it is drawn.
static func tread_y(r: Dictionary, b: Array) -> float:
	var n := int(r.get("steps", 0))
	var from := float(r.get("steps_from", 0.0))
	var run := float(r.get("steps_to", 0.0)) - from
	if n < 1 or run <= 0.0 or b[0] <= from or b[0] >= from + run:
		return b[2]
	return float(r.y0) + (float(r.y2) - float(r.y0)) * (floorf((b[0] - from) / run * n) + 0.5) / n


## The way's own paving as one shape, from its start to its end (D3: or from so many metres along it to so many).
static func shape(r: Dictionary, half: float, from := 0.0, to := INF) -> PackedVector2Array:
	var line: PackedVector2Array = r.line
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var each := float(r.long) / maxi(1, line.size() - 1)         # (its points lie evenly along it)
	for i in range(clampi(floori(from / each), 0, line.size() - 2), clampi(ceili(minf(to, float(r.long)) / each), 1, line.size() - 1) + 1):
		var n := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
		a.append(line[i] + n * half)
		b.append(line[i] - n * half)
	b.reverse()
	a.append_array(b)
	return a
