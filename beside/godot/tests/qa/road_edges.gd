extends RefCounted
## KA3 piece 6: does the road tool catch on the edges of piazzas and quays, and does its preview show the road that is then built? Lines begin with "Roads".
##   --play --plotdraw --askplots --qa=res://tests/qa/road_edges.gd --qasave=late      (without a window; two minutes)
## 1. a click within 2 m of an edge that has land before it catches it (or a lane, a lane's end, steps)   2. a road through the sea or over a quay is refused
## 3. some roads are built as shown: the heights are the same within 5 cm   4. what one move of the mouse costs
var m
var f
var bad := 0


func say(ok: bool, words: String) -> void:
	bad += 0 if ok else 1
	print("Roads %s: %s" % ["ok   " if ok else "WRONG", words])


func frames(n: int) -> void:
	for i in n:
		await m.get_tree().process_frame


func run(m_) -> void:
	m = m_
	f = m.field
	await frames(12)
	m.get_viewport().disable_3d = true
	f.finish_steps()
	await frames(6)
	f.set_tool("draw")
	var R = f.roads()
	var M = f.meets()
	var all := 0
	var kinds := {}
	var lost := []
	var good := []                                             # [the spot before the edge, a spot further out]
	for n in M.surf.size():
		var S: Dictionary = M.surf[n]
		if not S.has("firm"):
			continue
		var ring: PackedVector2Array = S.ring
		for i in ring.size():
			var a := ring[i]
			var b := ring[(i + 1) % ring.size()]
			for k in maxi(1, int(a.distance_to(b))):
				var q := a.lerp(b, (k + 0.5) / maxi(1, int(a.distance_to(b))))
				var out: Vector2 = M._out_at(ring, q)
				var land := true
				for d: float in [0.6, 1.2, 2.0, 3.0]:
					land = land and f.height_raw(q.x + out.x * d, q.y + out.y * d) > 0.2 and M.paving_at(q + out * d) < 0
				if not land:
					continue
				all += 1
				f.drawing = [q + out * 9.0]
				var t: Dictionary = R.to(q + out * 2.0)
				kinds[t.kind] = int(kinds.get(t.kind, 0)) + 1
				if t.kind == "free":
					lost.append("%.0f,%.0f" % [q.x, q.y])
				elif t.kind == "edge" and not t.edge.has("flight") and i % 3 == 0:
					good.append([q, out, S.k])
	f.drawing = []
	say(lost.is_empty(), "%d spots 2 m before an edge: %s; not caught %d %s" % [all, str(kinds), lost.size(), str(lost.slice(0, 12))])
	var wet := 0
	var let := []
	for n in M.surf.size():                                    # from one side of a quay to the other, and through the sea before it
		if M.surf[n].k != "quay":
			continue
		var c: Vector2 = Quay.box_of(M.surf[n].poly).get_center()
		var r: float = Quay.box_of(M.surf[n].poly).size.length() * 0.5 + 6.0
		for k in 8:
			var d := Vector2.from_angle(PI * k / 8.0)
			wet += 1
			var rr: Dictionary = f.route_round([c - d * r, c + d * r])
			if (rr.bad as Array).is_empty():
				var line := Plots.smooth(rr.pts, false, 0.5)
				var over := Array(line).filter(func(p): return R.on_quay(p) or f.height_raw(p.x, p.y) < 0.0).size()
				if over > 4:
					let.append("%.0f,%.0f way %d" % [c.x, c.y, k])
	say(let.is_empty(), "%d roads across quays: let through sea or paving %d %s" % [wet, let.size(), str(let.slice(0, 8))])
	# what a move of the mouse costs
	var pts := []
	for g in good:
		for d: float in [1.0, 3.0, 6.0]:
			pts.append([g[0] + g[1] * 12.0, g[0] + g[1] * d])
	var ts := []
	var parts := []
	for e in pts.slice(0, 120):
		f.drawing = [e[0]]
		f._hover = e[1]
		f._hover_ok = true
		var t0 := Time.get_ticks_usec()
		f._draw_preview()
		var t1 := Time.get_ticks_usec()
		R._last_key = 0
		var sn: Dictionary = R.to(e[1])
		R.trial(sn.pts, false)
		parts.append((Time.get_ticks_usec() - t1) * 0.001)
		ts.append((t1 - t0) * 0.001)
	ts.sort()
	parts.sort()
	if not ts.is_empty():
		print("Roads: one move of the mouse: middle %.1f ms, longest %.1f ms; of it where it joins and how it lies: middle %.1f, longest %.1f" % [ts[ts.size() / 2], ts[-1], parts[parts.size() / 2], parts[-1]])
	f.drawing = []
	# built as shown
	var step := maxi(1, good.size() / 9)
	var worst := 0.0
	var tried := 0
	for k in range(0, good.size(), step):
		var g: Array = good[k]
		f.drawing = [g[0] + g[1] * 11.0 + (g[1] as Vector2).orthogonal() * 3.0]
		f._hover = g[0] + g[1] * 1.5
		f._hover_ok = true
		f._draw_preview()
		var said: String = R.says
		var rr: Dictionary = f.route_round(R.to(f._hover).pts)
		if not (rr.bad as Array).is_empty() or R.last.is_empty():
			f.drawing = []
			continue
		var shown: Dictionary = R.last.duplicate()
		var was: int = f.plots.paths.size()
		f._click()
		f.finish_steps()
		await frames(3)
		if f.plots.paths.size() != was + 1:
			say(false, "a road to %.0f,%.0f was not made: %s" % [g[0].x, g[0].y, str(f.note)])
			f.drawing = []
			continue
		tried += 1
		f._lane_heights()
		var L: Dictionary = f.plots.lines[-1]
		var most := 0.0
		var where := Vector2.ZERO
		if (L.pts as PackedVector2Array).size() == (shown.line.pts as PackedVector2Array).size():
			for i in L.pts.size():
				var by: float = absf(float(f.lane_ys[-1][i]) - float(shown.ys[i])) + (L.pts[i] as Vector2).distance_to(shown.line.pts[i])
				if by > most:
					most = by
					where = L.pts[i]
		else:
			most = 9.0
		worst = maxf(worst, most)
		say(most <= 0.05, "%s at %.0f,%.0f: \"%s\" built %.3f m off what was shown (at %.1f,%.1f)" % [g[2], g[0].x, g[0].y, said, most, where.x, where.y])
		if g[2] == "quay" and " step" in said:                     # the steps it promised are on the quay
			var got := ""
			for q in f.quays().standing():
				for w in f.quays()._find_ways(q):
					if str(w.get("touch", "")) == "l%d" % (f.plots.lines.size() - 1) or str(w.get("also", "")) == "l%d" % (f.plots.lines.size() - 1):
						got += "%s %s, " % [str(w.get("n", "")), str(w.kind)]
			say("steps" in got, "   its way on to the quay: %s" % got)
		f.plots.remove_path(f.plots.paths.size() - 1)
		f.refresh()
		f.finish_steps()
		await frames(3)
	print("Roads: %d built, the worst %.3f m off" % [tried, worst])
	print("Roads: %s" % ("PASS" if bad == 0 else "FAIL, %d wrong" % bad))
	m.get_tree().quit()
