extends "res://tests/play/play_test.gd"
## Rows of houses, annexes, paving, steps and what a lane drawn beside them may do.


## R1 (v1.173): every stored (approved) plot as one line: its outline, the way it faces, its town, its
## families and their levels, the house's level, trade, roof and stone. Sorted by id.
func _fixed_sum() -> Array:
	var by := {}
	for h in game.field.plots.houses:
		if str(h.get("kind", "")) != "annex" and h.has("pid"):
			by[str(h.pid)] = h
	var ids: Array = Play.fixed.keys()
	ids.sort()
	var out := []
	for id in ids:
		var f: Dictionary = Play.fixed[id]
		var ol := []
		for q in f.poly:
			ol.append("%.2f,%.2f" % [(q as Vector2).x, (q as Vector2).y])
		for x in f.get("annexes", []):
			for q in x.poly:
				ol.append("+%.2f,%.2f" % [(q as Vector2).x, (q as Vector2).y])
		var n := int(Play.homes.get(id, 0))
		var ls := []
		for fl in n:
			ls.append(int(game.field.households.levels.get("%s/%d" % [id, fl], 0)))
		var h: Dictionary = by.get(id, {})
		out.append("%s: outline %s facing %.3f,%.3f town %d | families %d levels %s house level %d trade %s roof %s stone %s built %s" % [id, " ".join(ol),
			(f.back as Vector2).x, (f.back as Vector2).y, Play.plot_town(f), n, str(ls), int(game.field.households.house_levels.get(id, 0)),
			str(h.get("use", "none" if n > 0 else "-")), str(Play.roof_of.get(id, "-")), str(Play.stone_of.get(id, "-")), str(game.field._built.has(id))])
	return out


## Is the plan still sound round the stored plots: every one on the plan with its stored outline, and no
## other plot overlapping one? Returns what is wrong ("" if nothing).
func _fixed_plan_fault() -> String:
	var seen := {}
	for h in game.field._planned:
		if str(h.get("kind", "")) == "annex":
			continue
		if h.has("pid"):
			seen[str(h.pid)] = true
			if str(h.poly) != str(Play.fixed.get(str(h.pid), {}).get("poly", [])):
				return "plot %s is on the plan with another outline" % str(h.pid)
			continue
		for id in Play.fixed:
			var f: Dictionary = Play.fixed[id]
			if (h.c as Vector2).distance_to(f.c) > float(h.r) + float(f.r):
				continue
			var small := []
			for q in h.poly:
				small.append((q as Vector2) + ((h.c as Vector2) - q).normalized() * 0.3)
			var shared := 0.0
			for piece in Geometry2D.intersect_polygons(PackedVector2Array(small), PackedVector2Array(f.poly)):
				shared += Plots._area(Array(piece))
			if shared > 0.5:
				return "a newly planned plot at %s overlaps stored plot %s" % [str(h.c), id]
	for id in Play.fixed:
		if not seen.has(id):
			return "stored plot %s is missing from the plan" % id
	return ""


func _fixed_step(what: String, base: Array) -> bool:
	var now := _fixed_sum()
	var bad := 0
	for i in maxi(base.size(), now.size()):
		if i >= base.size() or i >= now.size() or base[i] != now[i]:
			bad += 1
			if bad <= 3:
				print("Fixed test:   was " + (base[i] if i < base.size() else "(none)"))
				print("Fixed test:   now " + (now[i] if i < now.size() else "(none)"))
	var fault := _fixed_plan_fault()
	var built := 0
	for id in Play.fixed:
		built += 1 if int(Play.homes.get(id, 0)) > 0 else 0
	print("Fixed test: %s: %d stored plots (%d built), %d families, %d plots on the plan: %s%s" % [what, now.size(), built, Play.families(),
		game.field._planned.filter(func(h): return h.kind != "annex").size(), "all the same" if bad == 0 else "%d CHANGED" % bad, "" if fault == "" else "; PLAN FAULT: " + fault])
	return bad == 0 and fault == ""


## The longest built row: [path index, side, [houses in order along the lane]].
func _fixed_row() -> Array:
	var rows := {}
	for h in game.field._planned:
		if str(h.get("kind", "")) == "annex" or int(h.get("path", -1)) < 0 or int(Play.homes.get(Play.plot_id(h), 0)) <= 0:
			continue
		var k := "%d/%d" % [int(h.path), int(h.side)]
		if not rows.has(k):
			rows[k] = []
		rows[k].append(h)
	var best := []
	for k in rows:
		if (rows[k] as Array).size() > best.size():
			best = rows[k]
	if best.is_empty():
		return []
	best.sort_custom(func(p, q): return float(p.s0) < float(q.s0))
	var run := [best[0]]                                         # the longest stretch of neighbours in it
	var top := [best[0]]
	for i in range(1, best.size()):
		if float(best[i].s0) - float(best[i - 1].s1) < 3.0:
			run.append(best[i])
		else:
			run = [best[i]]
		if run.size() > top.size():
			top = run.duplicate()
	return [int(best[0].path), int(best[0].side), top]


## R2: the least distance from a lane's centre line to the outline of any stored plot or placed building
## (-1 if it runs inside one).
func _round_clear(line: PackedVector2Array) -> float:
	var shapes := []
	for id in Play.fixed:
		shapes.append(Play.fixed[id].poly)
	for s in game.field.services:
		if not Towns.is_well(str(s.kind)) and not Towns.is_stall(str(s.kind)) and not bool(Households.cfg.services.get(str(s.kind), {}).get("shore", false)):
			shapes.append(PlotField.service_shape(s))
	var d := INF
	for q in line:
		for sh in shapes:
			if Geometry2D.is_point_in_polygon(q, PackedVector2Array(sh)):
				return -1.0
			for e in sh.size():
				d = minf(d, Geometry2D.get_closest_point_to_segment(q, sh[e], sh[(e + 1) % sh.size()]).distance_to(q))
	return d


## R6: close a block of lanes beside the first town and look at what the game makes inside it.
func _block_test() -> void:
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	if well == null:
		print("Block test: FAIL no piazza")
		game.get_tree().quit()
		return
	var at: Vector2 = well.at
	var best := -1e9
	var c := at
	for k in 24:                                             # the side with the highest ground a little way out: dry land
		for dist in [34.0, 44.0]:
			var q: Vector2 = at + Vector2.from_angle(TAU * k / 24.0) * dist
			var low := 1e9
			for j in 8:
				var e: Vector2 = q + Vector2.from_angle(TAU * j / 8.0) * 14.0
				low = minf(low, game.field.height(e.x, e.y))
			if low > best:
				best = low
				c = q
	var pts := []
	for k in 16:                                             # a rounded block about 26 m by 20 m
		var ang := TAU * k / 16.0
		pts.append(c + Vector2(cos(ang) * 13.0, sin(ang) * 10.0))
	game.field.plots.add_path(pts, true)
	var only := OS.get_cmdline_user_args().has("--blockonly")       # for pictures: leave it standing
	var ok := true
	var was := PlotField.block_paving
	var modes := [was] if only else [true, false]
	for paved in modes:
		PlotField.block_paving = paved
		game.field.refresh()
		var rows := 0
		if game.field.rows_mi.mesh != null:
			for si in game.field.rows_mi.mesh.get_surface_count():
				rows += game.field.rows_mi.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX].size()
		var cut_in := 0
		var seen := 0
		for dz in range(-8, 9, 2):
			for dx in range(-11, 12, 2):
				var q := c + Vector2(dx, dz)
				if game.field.plots.enclosed_at(q):
					seen += 1
					if game.field.cut_at(q) or not is_nan(game.field.court_at(q)):
						cut_in += 1
		print("Block test: inside-block paving %s: %d closed block(s); %d spots looked at inside, %d of them levelled or with the hill cut away; %d levelled courtyard(s); %d corners of cobble paving drawn in all" % [
			"ON (as before)" if paved else "off", game.field.plots.blocks, seen, cut_in, game.field.courts, rows])
		if paved:
			ok = ok and (only or (game.field.plots.blocks >= 1 and seen > 0))
		else:
			ok = ok and game.field.courts == 0 and game.field.court_draw.size() == 0 and seen > 0
	if only:
		print("Block test: the block is centred on %s, ground %.1f m" % [str(c), game.field.height(c.x, c.y)])
		return
	PlotField.block_paving = was
	print("Block test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


## A4: the ground behind each of these houses' back walls, out to `reach` metres or the lane: spots paved.
func _back_paved(row: Array, reach: float, was := {}, keep := {}) -> Array:
	var P: Plots = game.field.plots
	var spots := 0
	var paved := 0
	for h in row:
		var cnt: int = (h.poly as Array).size()
		var p: Vector2 = h.poly[2]
		var q: Vector2 = h.poly[3 % cnt]
		var out: Vector2 = h.back
		for f in [0.15, 0.32, 0.5, 0.68, 0.85]:
			var t := 0.15
			while t <= reach:
				var at := p.lerp(q, f) + out * t
				if P.lane_dist(at) <= P.half_w:
					break
				spots += 1
				for w in P.wedges:
					if Geometry2D.point_is_inside_triangle(at, w[0], w[1], w[2]) or Geometry2D.point_is_inside_triangle(at, w[0], w[2], w[3]):
						keep[at.snapped(Vector2(0.01, 0.01))] = true
						if was.has(at.snapped(Vector2(0.01, 0.01))):
							break                                   # it was paved before the lane was drawn: not this lane's doing
						paved += 1
						if OS.get_cmdline_user_args().has("--backlanedebug") and not Plots.back_paving:
							print("BL paved: house %s kind %s f=%.2f t=%.2f at %s" % [str(h.get("pid", "-")), str(h.kind), f, t, str(at.snapped(Vector2(0.1, 0.1)))])
						break
				t += 0.3
	return [spots, paved]


## A4: find a row of built houses with open ground behind, draw a lane close behind their backs, and count
## the paving at the backs: with the old rule (Plots.back_paving) and with the new one. Fronts stay as they were.
func _backlane_test(only: bool) -> void:
	if Engine.has_meta("bl_done"):
		return
	Engine.set_meta("bl_done", true)
	var P: Plots = game.field.plots
	var by := {}
	for h in P.houses:
		if h.has("pid") and (h.poly as Array).size() == 4 and not str(h.kind) in ["through", "wedge", "annex", "infill"] and int(h.get("path", -1)) >= 0:
			var free := true                                   # open ground behind: no lane, no house
			for t in [1.0, 2.5, 4.0, 6.0]:
				var at: Vector2 = ((h.poly[2] as Vector2) + h.poly[3]) * 0.5 + (h.back as Vector2) * t
				free = free and P.lane_dist(at) > P.half_w + 1.0 and game.field.height_raw(at.x, at.y) > 0.6
				for o in P.houses:
					free = free and not Plots._inside(o.poly, at)
			if free:
				var key := "%d/%d" % [int(h.path), int(h.get("side", 1))]
				if not by.has(key):
					by[key] = []
				(by[key] as Array).append(h)
	var row := []
	for key in by:
		var arr: Array = by[key]
		arr.sort_custom(func(a, b): return float(a.get("s0", 0.0)) < float(b.get("s0", 0.0)))
		var run := [arr[0]]
		for i in range(1, arr.size()):
			if ((arr[i].c as Vector2).distance_to(arr[i - 1].c)) < 12.0 and (arr[i].back as Vector2).dot(run[0].back) > 0.985 and run.size() < 6:   # a straight stretch
				run.append(arr[i])
			else:
				if run.size() > row.size():
					row = run
				run = [arr[i]]
		if run.size() > row.size():
			row = run
	if row.size() < 2:
		print("Back lane test: FAIL no row of 2 built houses with open ground behind was found")
		if not only:
			game.get_tree().quit()
		return
	var before_f := _apron_gaps()
	var behind := 0.9                                         # the lane's edge this far behind the backs
	for wa in OS.get_cmdline_user_args():
		if wa.begins_with("--backlanegap="):
			behind = float(wa.trim_prefix("--backlanegap="))
	var gap := P.half_w + behind
	var pts := []
	var first: Dictionary = row[0]
	var last: Dictionary = row[-1]
	var d0: Vector2 = ((first.poly[2] as Vector2) - first.poly[3]).normalized()
	var m0: Vector2 = ((first.poly[2] as Vector2) + first.poly[3]) * 0.5 + (first.back as Vector2) * gap
	var m1: Vector2 = ((last.poly[2] as Vector2) + last.poly[3]) * 0.5 + (last.back as Vector2) * gap
	if (m1 - m0).dot(d0) < 0.0:
		d0 = -d0
	pts.append(m0 - d0 * 8.0)
	var deep := 0.0                                           # the lane runs evenly behind the deepest house of the row
	for h in row:
		deep = maxf(deep, (((h.poly[2] as Vector2) + h.poly[3]) * 0.5).distance_to(((h.poly[0] as Vector2) + h.poly[1]) * 0.5))
	for h in row:
		pts.append(((h.poly[0] as Vector2) + h.poly[1]) * 0.5 + (h.back as Vector2) * (deep + gap))
	pts[0] = (pts[1] as Vector2) - d0 * 8.0
	pts.append((pts[-1] as Vector2) + d0 * 8.0)
	var polys := {}
	for h in P.houses:
		if h.has("pid"):
			polys[str(h.pid)] = PackedVector2Array(h.poly)
	var was := {}
	_back_paved(row, 6.0, {}, was)                          # what was paved behind them already
	game.field.plots.add_path(pts, false)
	var flag_was := Plots.back_paving
	var res := {}
	var fronts := {}
	for old in [true, false]:
		Plots.back_paving = old
		game.field.refresh()
		res[old] = _back_paved(row, 6.0, was)
		fronts[old] = _apron_gaps()
		for wa in OS.get_cmdline_user_args():
			if wa.begins_with("--backlaneshot="):
				var c3: Vector2 = (m0 + m1) * 0.5
				await _click_world(Vector3(c3.x, game.field.height(c3.x, c3.y) + 1.0, c3.y))
				for i in 8:
					await game.get_tree().process_frame
				game.get_viewport().get_texture().get_image().save_png(wa.trim_prefix("--backlaneshot=").replace(".png", "_old.png" if old else "_new.png"))
	Plots.back_paving = flag_was
	game.field.refresh()
	print("Back lane test: the row is round (%.0f, %.0f), height %.1f" % [((m0 + m1) * 0.5).x, ((m0 + m1) * 0.5).y, game.field.height(((m0 + m1) * 0.5).x, ((m0 + m1) * 0.5).y)])
	var same := true
	for h in P.houses:
		if h.has("pid") and polys.has(str(h.pid)):
			same = same and PackedVector2Array(h.poly) == (polys[str(h.pid)] as PackedVector2Array)
	var ok: bool = (int(res[true][1]) > 0 or behind > 1.3) and int(res[false][1]) == 0 and int(fronts[false].bare) <= int(before_f.bare) and same
	print("Back lane test: %s: a lane drawn %.1f m behind a row of %d built houses; by the old rule %d of %d spots behind their backs were paved; now %d of %d; bare spots before house fronts: %d before the lane, %d after (of %d); every built house kept its outline: %s" %
		["PASS" if ok else "FAIL", behind, row.size(), int(res[true][1]), int(res[true][0]), int(res[false][1]), int(res[false][0]), int(before_f.bare), int(fronts[false].bare), int(fronts[false].spots), "yes" if same else "NO"])
	if not only:
		game.get_tree().quit()


## R7: the ground between each house front and its lane, spot by spot: paved or bare.
func _apron_gaps() -> Dictionary:
	var P: Plots = game.field.plots
	var lim := float(P.cfg.fill.get("apron_max", 4.0))
	var spots := 0
	var bare := 0
	var worst := 0.0
	var worst_at := Vector2.ZERO
	var fronts := 0
	for h in P.houses:
		if str(h.get("kind", "")) == "annex" or not h.has("poly"):
			continue
		var a: Vector2 = h.poly[0]
		var b: Vector2 = h.poly[1]
		var out := Vector2((b - a).y, -(b - a).x).normalized()
		if out.dot((a + b) * 0.5 - (h.c as Vector2)) < 0.0:
			out = -out
		fronts += 1
		for f in [0.15, 0.32, 0.5, 0.68, 0.85]:
			var at := a.lerp(b, f)
			var gap := -1.0
			var t := 0.1
			while t <= lim:
				if P.lane_dist(at + out * t) <= P.half_w:
					gap = t
					break
				t += 0.1
			if gap < 0.3:
				continue                                         # the lane is at the wall, or further off than the limit
			if gap > worst:
				worst = gap
				worst_at = at
			t = 0.15
			while t < gap - 0.1:
				var q := at + out * t
				spots += 1
				var paved := false
				for w in P.wedges:
					if Geometry2D.point_is_inside_triangle(q, w[0], w[1], w[2]) or Geometry2D.point_is_inside_triangle(q, w[0], w[2], w[3]):
						paved = true
						break
				if not paved:
					for o in P.houses:
						if o != h and Plots._inside(o.poly, q):
							paved = true                         # a neighbour stands there
							break
				if not paved:
					bare += 1
					if OS.get_cmdline_user_args().has("--aprondebug"):
						print("bare: front %s-%s f=%.2f t=%.2f gap=%.1f pid=%s" % [str(a), str(b), f, t, gap, str(h.get("pid", "-"))])
				t += 0.3
	return {"fronts": fronts, "spots": spots, "bare": bare, "worst": worst, "at": worst_at}


func _apron_test() -> void:
	var only := OS.get_cmdline_user_args().has("--aprononly")       # for pictures
	var was := Plots.apron_reach
	# a lane with a tight bend beside the first town, on the driest ground near it: fronts are straight, so on
	# the outside of the bend the lane swings away from them
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	if well != null:
		var best := -1e9
		var c: Vector2 = well.at
		for k in 24:
			for dist in [40.0, 55.0, 70.0]:
				var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * dist
				var low := 1e9
				var high := -1e9
				for j in 8:
					var e: Vector2 = q + Vector2.from_angle(TAU * j / 8.0) * 16.0
					low = minf(low, game.field.height(e.x, e.y))
					high = maxf(high, game.field.height(e.x, e.y))
				var score := (0.0 if low > 1.0 else -100.0) - (high - low)       # dry, and as level as can be found
				if score > best:
					best = score
					c = q
		var pts := []
		for k in 13:                                           # an S: two arcs of 11 m radius
			var ang := PI * k / 12.0
			pts.append(c + Vector2(-11.0 + cos(PI - ang) * 11.0, -sin(ang) * 11.0))
		for k in range(1, 13):
			var ang := PI * k / 12.0
			pts.append(c + Vector2(11.0 - cos(ang) * 11.0, sin(ang) * 11.0))
		game.field.plots.add_path(pts, false)
		game.field.refresh()
		var put := 0
		for hq in game.field._planned:                              # every plot along it approved, with a family in it
			var near := false
			for q in pts:
				near = near or (hq.m as Vector2).distance_to(q) < 7.0
			var li := 0                                          # which side of the lane: only the left side gets houses
			for k in pts.size():
				if (hq.m as Vector2).distance_to(pts[k]) < (hq.m as Vector2).distance_to(pts[li]):
					li = k
			var along: Vector2 = (pts[mini(li + 1, pts.size() - 1)] as Vector2) - pts[maxi(li - 1, 0)]
			near = near and along.cross((hq.m as Vector2) - pts[li]) < 0.0
			if near and str(hq.get("kind", "")) != "annex" and not Play.is_approved(hq):
				Play.approved.append(hq.m)
				Play.approved_town.append(int(well.get("town", 0)))
				Play.homes[Play.plot_id(hq)] = 1
				put += 1
		game.field.refresh()
		game.field.refresh(false)
		# the houses are built and stay where they are (v1.173); now the lane is redrawn bending away from them,
		# up to 2.6 m off in the middle of each bend
		var moved := []
		for k in pts.size():
			var al: Vector2 = ((pts[mini(k + 1, pts.size() - 1)] as Vector2) - pts[maxi(k - 1, 0)]).normalized()
			moved.append((pts[k] as Vector2) + Vector2(-al.y, al.x) * 2.6 * absf(sin(TAU * k / float(pts.size() - 1))))
		game.field.plots.paths[-1].pts = moved
		game.field.refresh()
		game.field.refresh(false)
		print("Apron test: %d houses stand along its left side; the lane is then moved up to 2.6 m away from them" % put)
		print("Apron test: a lane with two tight bends is laid at %s (ground %.1f m)" % [str(c), game.field.height(c.x, c.y)])
	var got := {}
	for on in ([was] if only else [false, true]):
		Plots.apron_reach = on
		game.field.refresh()
		var g := _apron_gaps()
		got[on] = g
		print("Apron test: paving %s: %d house fronts; %d spots looked at between a front and its lane, %d bare; the widest gap is %.1f m at %s (ground %.1f m)" % [
			"to the lane's edge" if on else "a fixed 1.4 m (as before)", g.fronts, g.spots, g.bare, g.worst, str(g.at), game.field.height(g.at.x, g.at.y)])
	if only:
		return
	Plots.apron_reach = was
	var ok: bool = int(got[true].bare) == 0 and int(got[true].spots) > 0
	print("Apron test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


## R8: a lane at about 30 degrees to the map; a chapel, a store house, a mule stable, a shrine and a wood store are
## placed beside it through the Build tool's own steps (place_spot, then place_service).
func _face_test() -> void:
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	if well == null:
		print("Face test: FAIL no piazza")
		game.get_tree().quit()
		return
	var u := Vector2.from_angle(deg_to_rad(30.0))
	var nrm := Vector2(-u.y, u.x)
	var best := -1e9
	var c: Vector2 = well.at
	var deg := 30.0
	for try_deg in [30.0, -30.0, 60.0, -60.0]:               # the lane slants across the map; which slant, and which side the buildings go, by the ground
		for side in [1.0, -1.0]:
			var tu: Vector2 = Vector2.from_angle(deg_to_rad(float(try_deg)))
			var tn: Vector2 = Vector2(-tu.y, tu.x) * float(side)
			for k in 48:
				for dist in [30.0, 40.0, 50.0, 60.0, 70.0, 85.0, 100.0, 120.0, 140.0, 160.0]:
					var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 48.0) * dist
					var low := 1e9
					var high := -1e9
					for t in range(-34, 35, 4):
						for off in [0.0, 4.0, 8.0, 13.0]:
							var e: Vector2 = q + tu * float(t) + tn * off
							low = minf(low, game.field.height(e.x, e.y))
							high = maxf(high, game.field.height(e.x, e.y))
					if low < 1.5 or high - low >= -best:
						continue
					var clear := true
					for h in game.field._planned:
						var hm: Vector2 = h.m
						clear = clear and Geometry2D.get_closest_point_to_segment(hm, q - tu * 34.0 + tn * 5.0, q + tu * 34.0 + tn * 5.0).distance_to(hm) > 20.0
					for sv in game.field.services:
						var sm: Vector2 = sv.at
						clear = clear and Geometry2D.get_closest_point_to_segment(sm, q - tu * 34.0 + tn * 5.0, q + tu * 34.0 + tn * 5.0).distance_to(sm) > 26.0
					if clear:
						best = -(high - low)
						c = q
						u = tu
						nrm = tn
						deg = float(try_deg)
	game.field.plots.add_path([c - u * 34.0, c + u * 34.0], false)
	game.field.refresh()
	var tid := int(well.get("town", 0))
	Towns.book(tid).purse = 99999
	Towns.book(tid).stock["stone"] = 999
	print("Face test: a lane at %.0f degrees to the map is laid through %s (ground %.1f m; the strip beside it rises and falls %.1f m)" % [deg, str(c), game.field.height(c.x, c.y), -best])
	var ok := true
	var made := []
	for item in [["chapel", 0], ["store_house", 0], ["mule_stable", 0], ["shrine", 0], ["wood_store", 0], ["store_house", 1]]:
		var kind := str(item[0])
		game.field.place_turn = int(item[1])
		# the mouse is run along the lane, 5 m off it on either side, until the ghost goes green (the island is steep)
		var spot := Vector2.INF
		var dry := "nowhere along the lane"
		for step in range(-30, 31, 2):
			for side in [1.0, -1.0]:
				if is_inf(spot.x):
					var hover: Vector2 = c + u * float(step) + nrm * (5.0 * float(side))
					var sp: Vector2 = game.field.place_spot(kind, hover)
					dry = game.field.place_service(kind, sp, false, true)
					if dry == "":
						spot = sp
		if is_inf(spot.x):
			print("Face test: %s NOT placed: %s" % [kind, dry])
			ok = false
			continue
		var n0: int = game.field.services.size()
		var why: String = game.field.place_service(kind, spot, true)
		if why != "" or game.field.services.size() != n0 + 1:
			print("Face test: %s NOT placed: %s (dry run said '%s')" % [kind, why, dry])
			ok = false
			continue
		var sv: Dictionary = game.field.services[-1]
		made.append(sv)
		var to_lane: Vector2 = ((game.field.plots.nearest(sv.at).point as Vector2) - (sv.at as Vector2)).normalized()
		var door := PlotField.door_dir(kind, PlotField.svc_yaw(sv)) if sv.has("face") else Vector2.ZERO
		var shape := PlotField.service_shape(sv)
		var edge: Vector2 = ((shape[1] as Vector2) - (shape[0] as Vector2)).normalized()
		var square := minf(absf(edge.dot(u)), absf(edge.cross(u)))        # 0 = an edge runs along the lane
		var nearest := 1e9
		for q in shape:
			nearest = minf(nearest, game.field.plots.lane_dist(q))
		var want := 1.0 if int(item[1]) == 0 else 0.0                     # a quarter turn by hand puts the door along the lane
		var good: bool = sv.has("face") and absf(door.dot(to_lane) - want) < 0.02 and square < 0.02 and nearest > game.field.plots.half_w - 0.05 and int(sv.get("turn", 0)) == int(item[1])
		print("Face test: %s%s: turned %.0f degrees; door %s the lane (%.2f); an edge within %.1f degrees of the lane's line; nearest corner %.1f m from the lane's middle: %s" % [
			kind, "" if int(item[1]) == 0 else " (R pressed once)", rad_to_deg(PlotField.svc_yaw(sv)) if sv.has("face") else 0.0,
			"towards" if door.dot(to_lane) > 0.98 else ("along" if absf(door.dot(to_lane)) < 0.05 else "NOT towards"), door.dot(to_lane), rad_to_deg(asin(clampf(square, 0.0, 1.0))), nearest, "ok" if good else "WRONG"])
		ok = ok and good
	game.field.place_turn = 0
	# away from any lane: as before, square to the map
	var far: Vector2 = c + nrm * 14.0
	var fs: Vector2 = game.field.place_spot("store_house", far)
	print("Face test: 14 m from the lane the store house is %s" % ("left where the mouse is, square to the map" if fs.distance_to(far) < 0.01 and is_nan(game.field.place_face) else "MOVED"))
	ok = ok and fs.distance_to(far) < 0.01 and is_nan(game.field.place_face)
	# with the rule off: no facing
	PlotField.face_on = false
	game.field.place_spot("chapel", c + u * 30.0 + nrm * 5.0)
	print("Face test: with the rule off (--noface) a chapel by the lane gets %s" % ("no facing" if is_nan(game.field.place_face) else "A FACING"))
	ok = ok and is_nan(game.field.place_face)
	PlotField.face_on = true
	if OS.get_cmdline_user_args().has("--faceonly"):                    # for pictures
		for sv in made:
			print("Face test: %s at %s y %.1f" % [str(sv.kind), str(sv.at), float(sv.y)])
		return
	# save and load: every facing kept
	var before := []
	for sv in made:
		before.append("%s %.4f %d" % [str(sv.kind), float(sv.get("face", -9.0)), int(sv.get("turn", 0))])
	var saved_ok := SaveGame.save(game.field, "facetest")
	var back: Dictionary = SaveGame.read("facetest")
	var after := []
	for sd in _face_saved(back):
		for sv in made:
			var at2 = sd.get("at")
			var p2 := Vector2(float(at2[0]), float(at2[1])) if at2 is Array else (at2 as Vector2 if at2 is Vector2 else Vector2.INF)
			if str(sd.get("kind", "")) == str(sv.kind) and p2.distance_to(sv.at) < 0.01:
				after.append("%s %.4f %d" % [str(sd.kind), float(sd.get("face", -9.0)), int(sd.get("turn", 0))])
	print("Face test: saved %s; %d of %d facings read back the same" % ["ok" if saved_ok else "FAILED", after.filter(func(x): return before.has(x)).size(), before.size()])
	ok = ok and saved_ok and after.size() == before.size() and after.all(func(x): return before.has(x))
	print("Face test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


## Every placed thing in a save file, wherever the file keeps them.
func _face_saved(d: Variant) -> Array:
	var out := []
	if d is Dictionary:
		if d.has("kind") and d.has("at"):
			out.append(d)
		for k in d:
			out.append_array(_face_saved(d[k]))
	elif d is Array:
		for v in d:
			out.append_array(_face_saved(v))
	return out


## R10: every house with an annex: is the joined outline one shape holding both? The biggest annex is picked for the picture.
func _annex_test() -> void:
	var P: Plots = game.field.plots
	if P.houses.filter(func(o): return o.kind == "annex").is_empty():
		# the scripted town has none yet: a lane with two tight bends, houses on both sides, leaves odd corners
		var well = null
		for sv in game.field.services:
			if Towns.is_well(str(sv.kind)) and not sv.has("site"):
				well = sv
				break
		var best := -1e9
		var c: Vector2 = well.at
		for k in 24:
			for dist in [40.0, 55.0, 70.0]:
				var q: Vector2 = (well.at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * float(dist)
				var low := 1e9
				var high := -1e9
				for j in 8:
					var e: Vector2 = q + Vector2.from_angle(TAU * j / 8.0) * 16.0
					low = minf(low, game.field.height(e.x, e.y))
					high = maxf(high, game.field.height(e.x, e.y))
				var score := (0.0 if low > 1.0 else -100.0) - (high - low)
				if score > best:
					best = score
					c = q
		# lanes that leave odd corners: tried in turn until the plan has an annex
		var shapes := {
			"a fork of two lanes 35 degrees apart": [[c, c + Vector2.from_angle(0.0) * 34.0], [c, c + Vector2.from_angle(deg_to_rad(35.0)) * 34.0]],
			"a fork of two lanes 55 degrees apart": [[c, c + Vector2.from_angle(0.0) * 34.0], [c, c + Vector2.from_angle(deg_to_rad(55.0)) * 34.0]],
			"a triangle of lanes": [[c + Vector2(-16, -10), c + Vector2(16, -10), c + Vector2(4, 14), c + Vector2(-16, -10)]],
			"a lane with a sharp corner": [[c + Vector2(-22, 0), c, c + Vector2.from_angle(deg_to_rad(-50.0)) * 24.0]],
			"two lanes crossing at 60 degrees": [[c - Vector2(22, 0), c + Vector2(22, 0)], [c - Vector2.from_angle(deg_to_rad(60.0)) * 20.0, c + Vector2.from_angle(deg_to_rad(60.0)) * 20.0]],
			"a five-sided block": [[c + Vector2(-14, -9), c + Vector2(10, -12), c + Vector2(17, 4), c + Vector2(0, 14), c + Vector2(-15, 6), c + Vector2(-14, -9)]]}
		var paths0: int = P.paths.size()
		var pts := []
		var used := ""
		for name in shapes:
			P.paths.resize(paths0)
			pts = []
			for line in shapes[name]:
				P.add_path(line, false)
				pts.append_array(line)
				for k in (line as Array).size() - 1:
					for f in [0.25, 0.5, 0.75]:
						pts.append((line[k] as Vector2).lerp(line[k + 1], f))
			game.field.refresh()
			var n: int = game.field._planned.filter(func(o): return o.kind == "annex").size()
			print("Annex test: %s: %d annex(es) on the plan" % [name, n])
			if n > 0:
				used = name
				break
		for hq in game.field._planned:
			var near := false
			for q in pts:
				near = near or (hq.m as Vector2).distance_to(q) < 9.0
			if near and str(hq.get("kind", "")) != "annex" and not Play.is_approved(hq):
				Play.approved.append(hq.m)
				Play.approved_town.append(int(well.get("town", 0)))
				Play.homes[Play.plot_id(hq)] = 1
		game.field.refresh()
		game.field.refresh(false)
		print("Annex test: %s is laid at %s and its plots built" % [used if used != "" else "(no shape made an annex)", str(c)])
	var with := 0
	var joined := 0
	var show = null
	var show_area := 0.0
	for h in P.houses:
		if h.kind == "annex":
			continue
		var mine := P.houses.filter(func(o): return o.kind == "annex" and o.has("owner") and int(o.owner) == P.houses.find(h))
		if mine.is_empty():
			continue
		with += 1
		var parts := []
		var outline: Array = game.field.whole_outline(h, parts)
		var want := Plots._area(h.poly)
		for o in mine:
			want += Plots._area(o.poly)
		var got := Plots._area(outline)
		var all_in := parts.size() == mine.size() and absf(got - want) < 0.08 * want
		for o in mine:
			var mid := Vector2.ZERO
			for q in o.poly:
				mid += (q as Vector2) / float((o.poly as Array).size())
			all_in = all_in and Geometry2D.is_point_in_polygon(mid, PackedVector2Array(outline))   # (the joined shape is not convex)
			if Plots._area(o.poly) > show_area and all_in:
				show_area = Plots._area(o.poly)
				show = h
		joined += 1 if all_in else 0
		if not all_in:
			print("Annex test: the house at %s: %d of its %d annexes joined; outline %.1f m2, house and annexes %.1f m2" % [str(h.m), parts.size(), mine.size(), got, want])
	var kinds := {}
	for o in P.houses:
		kinds[o.kind] = int(kinds.get(o.kind, 0)) + 1
	var planned_annexes: int = game.field._planned.filter(func(o): return o.kind == "annex").size()
	print("Annex test: shown plots by kind %s; annexes on the whole plan: %d" % [str(kinds), planned_annexes])
	print("Annex test: %d houses have an annex; %d of them make one outline with it" % [with, joined])
	if show != null:
		game.field.set_view("boxes")
		game.field.picked = show.m
		game.field._draw_plots()
		game.field._draw_preview()
		print("Annex test: the house at %s (ground %.1f m) is picked: its annex is %.1f m2; the highlight goes round %d corners (the house alone has %d)" % [
			str(show.m), game.field.height(show.m.x, show.m.y), show_area, (game.field.whole_outline(show) as Array).size(), (show.poly as Array).size()])
	if OS.get_cmdline_user_args().has("--annexonly"):
		return
	print("Annex test: %s" % ("PASS" if with > 0 and joined == with else "FAIL"))
	game.get_tree().quit()


func _paving_test() -> void:
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and not sv.has("site"):
			well = sv
			break
	if well == null:
		print("Paving test: FAIL no piazza")
		game.get_tree().quit()
		return
	var at: Vector2 = well.at
	var only := OS.get_cmdline_user_args().has("--pavingonly")      # for pictures: leave the refused path on show
	var out := func(ang: float, extra: float) -> Vector2: return at + Vector2.from_angle(ang) * (Towns.rim(at, ang) + extra)
	var best := 0.0                                                # the two opposite sides with most open land beyond them
	var ba := 0.0
	for k in 24:
		var ang := TAU * k / 24.0
		var lowest := minf(game.field.height(out.call(ang, 9.0).x, out.call(ang, 9.0).y), game.field.height(out.call(ang + PI, 9.0).x, out.call(ang + PI, 9.0).y))
		if lowest > best:
			best = lowest
			ba = ang
	var a: Vector2 = out.call(ba, 9.0)
	var b: Vector2 = out.call(ba + PI, 9.0)
	var paths0: int = game.field.plots.paths.size()
	game.field.set_tool("draw")
	game.field._hover_ok = true
	var ok := true
	# 1. straight across the paving
	game.field._hover = a
	game.field._click()
	game.field._hover = b
	game.field._click()
	var seen: Dictionary = game.field.route_round(game.field.drawing)
	game.field.finish_path()
	var refused: bool = game.field.plots.paths.size() == paths0 and bool(seen.get("paving", false)) and (seen.bad as Array).size() >= 1
	print("Paving test: a path clicked across the piazza: %d red stretch(es), %s; the game says: %s" % [(seen.bad as Array).size(), "refused" if refused else "KEPT", game.field.note])
	ok = ok and refused
	if only:
		game.field._draw_preview()
		print("Paving test: from %s to %s, the piazza at %s" % [str(a), str(b), str(at)])
		return
	game.field.cancel_path()
	# 2. from outside to the piazza's edge: kept
	var edge: Vector2 = out.call(ba, 0.0)
	game.field._hover = a
	game.field._click()
	game.field._hover = edge
	game.field._click()
	var seen2: Dictionary = game.field.route_round(game.field.drawing)
	game.field.finish_path()
	var kept: bool = game.field.plots.paths.size() == paths0 + 1
	print("Paving test: a path that ends at the piazza's edge: %s (%d red)%s" % ["kept" if kept else "REFUSED", (seen2.bad as Array).size(), "" if kept else "; the game says: " + game.field.note])
	ok = ok and kept
	# 3. with the rule off a path across is kept (old saves keep theirs: lanes already there are never looked at)
	PlotField.paving_on = false
	var seen3: Dictionary = game.field.route_round([a, b])
	PlotField.paving_on = true
	print("Paving test: with the rule off the same path has %d red" % (seen3.bad as Array).size())
	ok = ok and not bool(seen3.get("paving", false))
	print("Paving test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


func _round_test() -> void:
	var only := OS.get_cmdline_user_args().has("--roundonly")       # for pictures: draw the lane and stay open
	var rows := {}
	for h in game.field._planned:
		if str(h.get("kind", "")) == "annex" or int(h.get("path", -1)) < 0 or int(Play.homes.get(Play.plot_id(h), 0)) <= 0:
			continue
		var k := "%d/%d" % [int(h.path), int(h.side)]
		if not rows.has(k):
			rows[k] = []
		rows[k].append(h)
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var best := 0
	for k in rows:
		var hs: Array = rows[k]
		hs.sort_custom(func(p, q): return float(p.s0) < float(q.s0))
		if hs.size() < 3 or hs.size() <= best:
			continue
		var mid: Dictionary = hs[hs.size() / 2]
		var pa: Vector2 = (mid.m as Vector2) - (mid.back as Vector2) * 1.5       # on the row's own lane, in front of its middle house
		var pb: Vector2 = (mid.m as Vector2) + (mid.back as Vector2) * (float(mid.d) + 9.0)   # 9 m behind its back wall
		if game.field.height(pb.x, pb.y) < 0.5:
			continue                                                    # the sea is behind this row
		a = pa
		b = pb
		best = hs.size()
	if best == 0:
		print("Round test: FAIL no built row with land behind it")
		game.get_tree().quit()
		return
	var base := _fixed_sum()
	var paths0: int = game.field.plots.paths.size()
	game.field.set_tool("draw")
	game.field._hover_ok = true
	var ok := true
	# 1. no way round (everything counts as sea): the stretch is red and the path is not kept
	if not only:
		var R: Dictionary = game.field.plots.cfg.lane.round
		var keep_h := float(R.min_height)
		R.min_height = 9999.0
		game.field._hover = a
		game.field._click()
		game.field._hover = b
		game.field._click()
		var seen: Dictionary = game.field.route_round(game.field.drawing)
		game.field.finish_path()
		var refused: bool = game.field.plots.paths.size() == paths0 and game.field.drawing.size() == 2 and (seen.bad as Array).size() >= 1
		print("Round test: no way round: %d red stretch(es), the path %s; the game says: %s" % [(seen.bad as Array).size(), "was refused" if refused else "WAS KEPT", game.field.note])
		ok = ok and refused
		game.field.cancel_path()
		R.min_height = keep_h
	# 2. the same two clicks, straight through the row
	game.field._hover = a
	game.field._click()
	game.field._hover = b
	var shown: Dictionary = game.field.route_round(game.field.drawing + [b])     # what the preview draws before the last click
	game.field._click()
	game.field.finish_path()
	var made: bool = game.field.plots.paths.size() == paths0 + 1
	var line: PackedVector2Array = game.field.plots.lines[-1].pts if made else PackedVector2Array()
	var clear := _round_clear(line) if made else -1.0
	if OS.get_cmdline_user_args().has("--rounddebug"):
		print("Round debug: route ", shown.pts)
		for i in range(0, line.size(), 4):
			print("Round debug: %s clear %.2f" % [str(line[i]), _round_clear(PackedVector2Array([line[i]]))])
	var straight := a.distance_to(b)
	var run := 0.0
	for i in line.size() - 1:
		run += line[i].distance_to(line[i + 1])
	print("Round test: a path clicked through a row of %d built houses: %s; the preview went round %d thing(s), %d red; the lane is %.0f m (%.0f m straight), its centre never nearer than %.2f m to a house or building (half a lane is %.2f m); it ends %.1f m from the second click" % [
		best, "kept" if made else "NOT KEPT (%s)" % game.field.note, int(shown.round), (shown.bad as Array).size(), run, straight, clear, game.field.plots.half_w,
		line[-1].distance_to(b) if made else -1.0])
	ok = ok and made and int(shown.round) >= 1 and clear >= game.field.plots.half_w - 0.05 and line[-1].distance_to(b) < 0.5
	ok = _fixed_step("after the lane", base) and ok
	if only:
		print("Round test: from %s to %s" % [str(a), str(b)])
		return
	# 3. a path that touches nothing is kept as clicked
	var free_a := b + (b - a).normalized() * 6.0
	var free: Dictionary = game.field.route_round([b, free_a])
	print("Round test: a path over open ground: went round %d thing(s)" % int(free.round))
	ok = ok and int(free.round) == 0 and (free.pts as Array).size() == 2
	print("Round test: %s" % ("PASS" if ok else "FAIL"))
	game.get_tree().quit()


func _fixed_test() -> void:
	if not game._fixed_before.is_empty():                                 # after the load
		await game.get_tree().process_frame
		var ok2 := _fixed_step("(e) saved and loaded", game._fixed_before)
		_save_test_days(3)
		var had := Play.families()
		print("Fixed test:     3 days played on: %d families (were %d), %d stored plots" % [Play.families(), had, Play.fixed.size()])
		print("Fixed test: %s" % ("PASS" if ok2 else "FAIL"))
		game.get_tree().quit()
		return
	var base := _fixed_sum()
	var row := _fixed_row()
	if (base.is_empty() and Play.fix_on) or row.is_empty():
		print("Fixed test: FAIL no built row to test on")
		game.get_tree().quit()
		return
	var hs: Array = row[2]
	print("Fixed test: before: %d stored plots, %d families; the row is %d built houses on lane %d" % [base.size(), Play.families(), hs.size(), int(row[0])])
	var ok := _fixed_step("before", base)
	var first: Dictionary = hs[0]
	var last: Dictionary = hs[-1]
	# (a) a lane close behind the row: 2.5 m behind the back walls, a little longer than the row
	var behind := []
	behind.append((first.poly[3] as Vector2) + (first.back as Vector2) * 2.5 - (first.dir as Vector2) * 7.0)
	for h in hs:
		behind.append(((h.poly[2] as Vector2) + h.poly[3]) * 0.5 + (h.back as Vector2) * 2.5)
	behind.append((last.poly[2] as Vector2) + (last.back as Vector2) * 2.5 + (last.dir as Vector2) * 7.0)
	if game.fixed_only == "" or game.fixed_only == "a":
		game.field.plots.add_path(behind, false)
		game.field.refresh()
		ok = _fixed_step("(a) a lane drawn 2.5 m behind the row", base) and ok
	if game.fixed_only != "":
		print("Fixed test: row middle %s back %s" % [str((first.c as Vector2).lerp(last.c, 0.5)), str(first.back)])
		return
	# (b) a lane beside it: from the row's own lane, past its end wall, up the hill
	var p0: Vector2 = (last.b as Vector2) + (last.dir as Vector2) * 3.0 - (last.back as Vector2) * 1.0
	game.field.plots.add_path([p0, p0 + (last.back as Vector2) * 14.0, p0 + (last.back as Vector2) * 28.0], false)
	game.field.refresh()
	ok = _fixed_step("(b) a lane drawn beside the row", base) and ok
	# (c) the lane the row faces is deleted, then drawn again
	var pi := int(row[0])
	var pts: Array = (game.field.plots.paths[pi].pts as Array).duplicate()
	var closed: bool = game.field.plots.paths[pi].closed
	game.field.plots.remove_path(pi)
	game.field.refresh()
	ok = _fixed_step("(c) the row's own lane deleted", base) and ok
	game.field.plots.add_path(pts, closed)
	game.field.refresh()
	ok = _fixed_step("(c) and drawn again", base) and ok
	# (d) the piazza enlarged (and raised and lowered)
	var well = null
	for sv in game.field.services:
		if Towns.is_well(str(sv.kind)) and int(sv.get("town", 0)) == Play.plot_town(first):
			well = sv
			break
	if well != null:
		var b := Towns.book(int(well.get("town", 0)))
		b.stock["stone"] = int(b.stock.get("stone", 0)) + 800
		b.purse = int(b.purse) + 800
		var given := Play.approved.size()
		var why: String = game.field.enlarge_piazza(well)
		if why != "" and "Press again" in why:
			print("Fixed test:   (the game asked first: %s)" % why)
			why = game.field.enlarge_piazza(well)
		given -= Play.approved.size()
		if given > 0:                                               # plots with no house, given up with the player's say-so: not a fault
			base = _fixed_sum()
		ok = _fixed_step("(d) the piazza enlarged to %.1f m across%s%s" % [Towns.radius_at(well.at) * 2.0, "" if why == "" else " (refused: %s)" % why,
			"" if given <= 0 else " (%d empty approved plots given up, asked first)" % given], base) and ok
		if well.has("pad_y"):
			for up in [true, false]:
				game.field.nudge_piazza(well, up)
			ok = _fixed_step("(d) the piazza raised and lowered", base) and ok
	if not ok:
		print("Fixed test: FAIL")
		game.get_tree().quit()
		return
	game._fixed_before = base
	if not SaveGame.save(game.field, "test"):
		print("Fixed test: FAIL: " + SaveGame.last_note)
		game.get_tree().quit()
		return
	game.field.load_game("test")
