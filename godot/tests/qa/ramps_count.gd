extends RefCounted
## R1: how many flights of public steps there are, and what the Logistics tool makes of each: a ramp at 1 in 5, a steeper one, or a refusal
## with its reason. Counts the town as it stands (a save with --qasave=<slot>), and then the same for quays tried all along its shore, one at a
## time (--along; nothing is built).
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/ramps_count.gd --along
var f: PlotField
var tally := {}


func run(m) -> void:
	for i in 10:
		await m.get_tree().process_frame
	f = m.field
	print("RAMPS the town as it stands")
	_flights(true)
	_say()
	if OS.get_cmdline_user_args().has("--along"):
		tally = {}
		print("RAMPS quays tried along the shore")
		_along()
		_say()
	m.get_tree().quit()


func _say() -> void:
	for k in tally:
		print("RAMPS %s: %s" % [k, str(tally[k])])


func _flights(lanes: bool) -> void:
	var list := f.ramps().flights()
	if lanes:
		for li in f.plots.lines.size():
			var pts: PackedVector2Array = f.plots.lines[li].pts
			var i := 0
			while i < pts.size() - 1:
				if Ramps._slope(pts, f.lane_ys[li], i) > f.STEP_GRADE:
					var st := Ramps.stretch(pts, f.lane_ys[li], i, f.STEP_GRADE)
					list.append({"of": "lane", "at": pts[(st[0] + st[1]) / 2], "li": li, "from": st[0], "to": st[1]})
					i = st[1]
				i += 1
	for F in list:
		var kind := str({"lane": "stepped lane", "way": "stone way of a quay" if F.has("q") else "stone way of a boat ramp", "quay": "steps on a quay", "pad": "piazza's stairs down to the land"}[F.of])
		if F.of == "quay" and str(F.w.kind) == "stairs":
			kind = "piazza's stairs on a quay"
		if F.has("ramp") or (F.of == "pad" and not lanes):
			continue
		var since := Time.get_ticks_usec()
		var r: Dictionary = f.ramps().offer(F)
		var ms := (Time.get_ticks_usec() - since) / 1000.0
		var got := ""
		if r.has("why"):
			got = "refused: " + str(r.why)
			for c in "0123456789":                                # (one line for each reason, whatever its numbers)
				got = got.replace(c, "")
		else:
			got = "1 in 5 or gentler" if float(r.grade) <= float(Ramps.cfg.easy) + 0.001 else "steeper, to 1 in 4"
		var K: Dictionary = tally.get_or_add(kind, {})
		K[got] = int(K.get(got, 0)) + 1
		print("  %s at %s: %s (%.1f ms)%s" % [kind, (F.at as Vector2).snapped(Vector2(0.1, 0.1)), r.why if r.has("why") else "%.1f m, 1 in %s, turned %d, %.1f m clear%s" % [r.long, Ramps.one_in(r.grade), int(r.get("turn", 0)), float(r.get("clear", 2.8)), " after a level way" if r.has("way") and r.way.has("slope") else ""], ms,
			" rise %.2f" % (float(r.y) - float(r.low)) if r.has("low") else ""])


func _along() -> void:
	var seen := {}
	for L in f.plots.lines:
		for q0: Vector2 in L.pts:
			for a in 12:
				for r: float in [4.0, 9.0, 14.0, 20.0]:
					var p := q0 + Vector2.from_angle(TAU * a / 12.0) * r
					var y := PlotField.height(p.x, p.y)
					if y < 0.0 or y > 1.2:
						continue
					var c := Vector2i((p / 9.0).floor())
					if not seen.has(c):
						seen[c] = p
	for c in seen:
		var q: Vector2 = seen[c]
		var up := Vector2(PlotField.height(q.x + 4, q.y) - PlotField.height(q.x - 4, q.y), PlotField.height(q.x, q.y + 4) - PlotField.height(q.x, q.y - 4))
		if up.length() < 0.05:
			continue
		var out := -up.normalized()
		for long: float in [16.0, 28.0]:
			for d: float in [0.0, 4.0]:
				var side := out.orthogonal() * long * 0.5
				var P: Dictionary = f.quays().look([q + out * d - side, q + out * d + side])
				if str(P.get("why", "?")) != "" or float(P.len) < long * 0.6:
					continue
				var fr := QuayTool.front(P.poly, P.pts, P.turns)
				var far := 0.0
				for x in P.poly:
					far = maxf(far, (fr[0] as Vector2).distance_to(x))
				var s := {"kind": "quay", "at": fr[0], "y": 0.0, "y_deck": QuayTool.deck(), "dir": fr[1], "pts": P.pts, "turns": P.turns, "poly": P.poly, "far": far, "area": P.area, "town": 0, "level": 1}
				f.services.append(s)
				print(" a quay at %s, %d m² in %d m" % [q.round(), int(P.area), int(P.len)])
				_flights(false)
				f.services.erase(s)
