extends SceneTree
## DEMO-TERR3 (3 Jan 2027): how much of Manarola's bare ground can be terraced and planted, and (from v1.621 on) sown as a flat field.
## godot --headless --path godot -s tests/qa/terrace_share.gd   (prints a table; the town is not on it: the bare land only)
## Each square metre of land 1.2 m or more above the sea is counted once:
##   "terrace": a wall's line lies downhill of it on its own height line and may carry a wall there (Terraces.may_lines, the very rule of a click)
##   "field":   FlatFields.may_at says a flat field may be sown there (only where there is such a rule)
##   and, beside, the share of those on which vines, lemons or olives grow (data/islands/manarola.json fertile).


func _init() -> void:
	Lands.ready()
	Lands.home = "manarola"
	Island.reset()
	Households.cfg = {}
	Households.ready()
	Island.ready()
	PlotField.land = "island"
	PlotField.hill = true
	PlotField.valley_parts(0.0, 0.0)
	Terraces.ready()
	Fertility.ready()
	for a in OS.get_cmdline_user_args():                       # (to try other limits: -- rock_from=128 least_long=4)
		var kv := a.split("=")
		Terraces.cfg.limits[kv[0]] = float(kv[1])
		print("  with %s = %s" % [kv[0], kv[1]])
	var s: Dictionary = Island.isles[0]
	var n: int = s.n
	var off: Vector2 = (s.at as Vector2) - Vector2(s.half, s.half)
	var H := Terraces.H
	var t0 := Time.get_ticks_msec()
	var lines := Terraces.may_lines(0)
	# the spots of every line by the height line they lie on, on a grid of 4 m
	var grid := {}
	for L in lines:
		for j in L[0].size():
			var p: Vector2 = L[0][j]
			var K := roundi(Terraces.hill(0, p) / H * int(Terraces.cfg.parts))
			var c := Vector3i(int(floor(p.x / 4.0)), int(floor(p.y / 4.0)), K)
			(grid.get_or_add(c, []) as Array).append([p, bool(L[1][j])])
	var FF = load("res://scripts/flat_fields.gd") if ResourceLoader.exists("res://scripts/flat_fields.gd") else null
	var land := 0
	var whys := {}
	var terr := 0
	var field := 0
	var either := 0
	var grows := {"vines": [0, 0, 0, 0], "lemons": [0, 0, 0, 0], "olives": [0, 0, 0, 0]}      # [terrace, field, either, anywhere], where it grows
	var far := float(Terraces.cfg.limits.most_deep) + 2.0
	for z in range(2, n - 2):
		for x in range(2, n - 2):
			var p := Vector2(x, z) + off
			var h := Terraces.hill(0, p)
			if h < float(Terraces.cfg.limits.foot):
				continue
			land += 1
			# its own line: the one below it, of the normal height (or a third between, as the foot of a lower one may be)
			var parts := int(Terraces.cfg.parts)
			var yes := false
			for dk in [0, 1, 2, 3]:
				var K: int = floori(h / H * parts) - dk
				if K < 1 or yes:
					continue
				var best := INF
				var best_yes := false
				var cx := int(floor(p.x / 4.0))
				var cz := int(floor(p.y / 4.0))
				var r := ceili(far / 4.0)
				for gz in range(cz - r, cz + r + 1):
					for gx in range(cx - r, cx + r + 1):
						for q in grid.get(Vector3i(gx, gz, K), []):
							var d := p.distance_squared_to(q[0])
							if d < best:
								best = d
								best_yes = q[1]
				# a wall of that line fills up to its height above its foot: this square is on its flat if it lies lower than that
				var rise := h - float(K) / parts * H
				if best_yes and sqrt(best) <= far and rise < float(Terraces.cfg.heights[-1]):
					yes = true
			var fy: bool = FF != null and FF.may_at(0, p) == ""
			if not yes and not fy:
				var g := Terraces.grad(0, p).length()
				var st := Terraces.land_stop(0, p)
				var why := st if st != "" else "gentle" if g * float(Terraces.cfg.limits.most_deep) < float(Terraces.cfg.heights[0]) else "steep" if g * float(Terraces.cfg.limits.least_deep) > float(Terraces.cfg.heights[-1]) else "other"
				whys[why] = int(whys.get(why, 0)) + 1
			terr += int(yes)
			field += int(fy)
			either += int(yes or fy)
			for k in grows:
				if Fertility.level_of(Fertility.value_on(0, k, p - (s.at as Vector2))) > Fertility.NONE:
					grows[k][0] += int(yes)
					grows[k][1] += int(fy)
					grows[k][2] += int(yes or fy)
					grows[k][3] += 1
	print("Manarola, bare land 1.2 m or more above the sea: %d m2 (%.1f s)" % [land, (Time.get_ticks_msec() - t0) / 1000.0])
	print("  can be terraced: %d m2 = %.1f%%" % [terr, 100.0 * terr / land])
	print("  can be a flat field: %d m2 = %.1f%%" % [field, 100.0 * field / land])
	print("  either: %d m2 = %.1f%%" % [either, 100.0 * either / land])
	for k in grows:
		print("  %s grow on %d m2 of the land; of that: terraced %d m2 (%.1f%% of the land), flat field %d m2, either %d m2 (%.1f%%)" % [k, grows[k][3], grows[k][0], 100.0 * grows[k][0] / land, grows[k][1], grows[k][2], 100.0 * grows[k][2] / land])
	print("  why the rest cannot (m2): %s   (gentle = flatter than a wall of %s m needs; steep = too steep for one of %s m; other = bends, too short a stretch, between lines)" % [str(whys), str(Terraces.cfg.heights[0]), str(Terraces.cfg.heights[-1])])
	# a typical wall: 20 m begun on 60 spots of cream line, seeded
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var deeps := []
	var tries := 0
	while deeps.size() < 60 and tries < 4000:
		tries += 1
		var L = lines[rng.randi() % lines.size()]
		var j := rng.randi() % (L[0] as PackedVector2Array).size()
		if not L[1][j]:
			continue
		var mid := Terraces.snap(L[0][j])
		if mid.is_empty():
			continue
		var back := Terraces.run(mid, false, 10.0)
		var on := Terraces.run(mid, true, 10.0)
		var P := Terraces.Draft.new(back[-1], Callable(), mid.K).to(on[-1])
		if P.ok and P.long > 15.0:
			deeps.append((float(P.deep[0]) + float(P.deep[1])) * 0.5 * float(P.long) / maxf(1.0, float(P.long)))
	deeps.sort()
	if not deeps.is_empty():
		print("  a typical wall of 20 m (%d tried): flat ground about %.1f m deep (middle of them; a quarter under %.1f, a quarter over %.1f) = about %d m2" % [deeps.size(), deeps[deeps.size() / 2], deeps[deeps.size() / 4], deeps[deeps.size() * 3 / 4], roundi(20.0 * deeps[deeps.size() / 2])])
	print("  island: %s" % str(s.name))
	quit(0)
