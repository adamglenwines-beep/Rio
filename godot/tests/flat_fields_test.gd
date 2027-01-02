extends SceneTree
## DEMO-TERR3 (3 Jan 2027): fields sown on flat ground with no wall (scripts/flat_fields.gd), the loosened terrace limits and the smaller harvests
## (data/terraces.json limits and fields, data/trades.json). On Manarola, where Adam saw flat ground fit for lemons that the game only let be planted behind a wall.
##   godot --headless --path godot -s tests/flat_fields_test.gd
var fails := 0
var good := 0


func ok(what: String, yes: bool, more := "") -> void:
	if yes:
		good += 1
	else:
		fails += 1
		print("FAIL: %s %s" % [what, more])


## The first spot of a square of the land, looked at every 3 m, that answers `want`.
func find(want: Callable) -> Vector2:
	for z in range(-180, 180, 3):
		for x in range(-180, 180, 3):
			var p := Vector2(x, z)
			if want.call(p):
				return p
	return Vector2.INF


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
	Trades.ready()
	Terraces.reset()
	var C := FlatFields.C()
	var L: Dictionary = Terraces.cfg.limits

	# ---- the numbers, and why they are what they are
	ok("flat enough for no wall: between two rows of lemon trees the ground rises less than the least step the game calls a wall",
		float(C.most_rise) * float(Terraces.cfg.crops.kinds.lemons.row) < float(Terraces.cfg.levels.step), "%.2f m" % (float(C.most_rise) * float(Terraces.cfg.crops.kinds.lemons.row)))
	ok("and it reaches up to where a wall of the normal height is too gentle (no ground between the two)", float(C.most_rise) >= Terraces.H / float(L.most_deep))
	ok("a field is big enough for a family", PI * pow(float(C.radius), 2.0) >= 2.0 * float(Terraces.cfg.crops.least_area))
	ok("the limits are loosened (DEMO-TERR3)", float(L.least_long) < 6.0 and float(L.turn) > 60.0 and int(L.rock_from) > 60 and float(L.rock_clear) < 1.0)
	var old := {"lemon_grower": [6, 3], "olive_grower": [6, 3], "winemaker": [8, 4]}
	for t in old:
		var T: Dictionary = Trades.cfg.trades[t]
		var was := 0.0
		var now := 0.0
		for d in range(int(T.full_within), int(T.near_within) + 1, 5):
			var k := clampf((d - float(T.full_within)) / (float(T.near_within) - float(T.full_within)), 0.0, 1.0)
			was += lerpf(old[t][0], old[t][1], k)
			now += float(Trades.supplies(t, {T.near: float(d)}))
		ok("%s: about 15 to 20 percent less over its reach" % t, now / was > 0.75 and now / was < 0.9, "%.0f%% less" % (100.0 - 100.0 * now / was))

	# ---- where a field may be
	var flat := find(func(p: Vector2) -> bool: return FlatFields.may_at(0, p) == "" and Fertility.level("lemons", p) == Fertility.FULL and FlatFields.plan(p, "lemons").ok)
	ok("Manarola has flat ground fit for lemons", flat != Vector2.INF)
	var steep := find(func(p: Vector2) -> bool: return Terraces.land_stop(0, p) == "" and Terraces.hill(0, p) > 5.0 and FlatFields.rise_at(0, p) > 0.4)
	ok("on a slope: build a terrace", FlatFields.may_at(0, steep) == "sloped" and not FlatFields.plan(steep, "lemons").ok and str(Terraces.word("sloped")).contains("terrace"), str(steep))
	var rock := find(func(p: Vector2) -> bool: return Terraces.land_stop(0, p) == "rock")
	ok("not on the cliffs' rock", FlatFields.may_at(0, rock) == "rock")
	var sea := find(func(p: Vector2) -> bool: return Terraces.hill(0, p) < 0.5 and Terraces.hill(0, p) > -5.0 and Terraces.land_stop(0, p) == "")
	ok("not by the sea", FlatFields.may_at(0, sea) in ["low", "off"], FlatFields.may_at(0, sea))
	ok("nothing chosen, nothing sown", FlatFields.plan(flat, "").why == "crop")
	var red := find(func(p: Vector2) -> bool: return FlatFields.may_at(0, p) == "" and Fertility.level("vines", p) == Fertility.NONE and FlatFields.plan(p, "vines").sown == 0)
	ok("where the crop does not grow, none is sown", red == Vector2.INF or FlatFields.plan(red, "vines").why == "soil")
	var P := FlatFields.plan(flat, "lemons")
	ok("a plan has its squares, all flat and all where lemons grow", P.sown >= int(Terraces.cfg.crops.least_area) and Array(P.squares).all(func(k):
		var q := Vector2(k % int(Island.isles[0].n), k / int(Island.isles[0].n)) - Vector2(Island.isles[0].half, Island.isles[0].half)
		return FlatFields.may_at(0, q) == "" and Fertility.level("lemons", q) > Fertility.NONE), "%d m2" % P.sown)
	var town := func(q: Vector2) -> String: return "house" if q.distance_to(flat) < 3.0 else ""
	ok("what the town stands on is left out", FlatFields.plan(flat, "lemons", town).sown < P.sown)

	# ---- sown: it works like a planted terrace
	Records.today = 100
	var F := FlatFields.add(P, 0)
	ok("one field", FlatFields.list.size() == 1 and FlatFields.field_at(flat) == int(F.id))
	ok("no second field on it, and no wall", FlatFields.may_at(0, flat) == "field")
	ok("a picker stands between the rows, not in a trunk", FlatFields.spots(F).all(func(q): return FlatFields.rows(F).all(func(t): return (t.at as Vector2).distance_to(q) > 1.2)))
	ok("lemon trees stand on it in rows", FlatFields.rows(F).size() >= 4 and FlatFields.rows(F).size() <= P.sown / 8, str(FlatFields.rows(F).size()))
	ok("young: nothing in the first year", Terraces.grounds("lemons").is_empty() and FlatFields.growing_all().size() == 1 and int(FlatFields.growing_all()[0].left) == Terraces.year())
	Records.today = 100 + Terraces.year()
	var G: Array = Terraces.grounds("lemons")
	ok("after a year it bears, as a terrace of lemons does", G.size() == 1 and int(G[0].field) == int(F.id) and float(G[0].bears) == 1.0 and FlatFields.growing_all().is_empty(), str(G))
	var home := flat + Vector2(float(C.radius) + 8.0, 0.0)
	var near := PlotField.near_dists(home)
	ok("a lemon grower beside it works there with a full harvest", near.has("lemons") and float(near.lemons) < 10.0 and Trades.supplies("lemon_grower", near) == int(Trades.cfg.trades.lemon_grower.feeds), str(near.get("lemons")))
	ok("vines are not lemons", not near.has("vines") or float(near.vines) > 20.0)

	# ---- saved and read again; a save from before has none
	var d = JSON.parse_string(JSON.stringify(Terraces.to_save()))
	Terraces.from_save(d)
	var F2 := FlatFields.field(int(F.id))
	ok("saved and read again", FlatFields.list.size() == 1 and not F2.is_empty() and Array(F2.squares) == Array(F.squares) and str(F2.crop) == "lemons" and int(F2.since) == int(F.since) and (F2.at as Vector2).distance_to(flat) < 0.01)
	ok("... and still bears", Terraces.grounds("lemons").size() == 1)
	var before = JSON.parse_string(JSON.stringify(Terraces.to_save()))
	(before as Dictionary).erase("flats")
	Terraces.from_save(before)
	ok("a save from v1.620 (no fields) reads with none", FlatFields.list.is_empty())
	Terraces.from_save(d)
	FlatFields.remove(int(F.id))
	ok("deleted: gone, and the ground free again", FlatFields.list.is_empty() and FlatFields.may_at(0, flat) == "" and Terraces.grounds("lemons").is_empty())

	# ---- vines: closer rows
	var vp := find(func(p: Vector2) -> bool: return FlatFields.plan(p, "vines").ok)
	if vp != Vector2.INF:
		var V := FlatFields.add(FlatFields.plan(vp, "vines"), 0)
		ok("a field of vines has its rows of vines", FlatFields.rows(V).size() > FlatFields.rows(F).size())
		FlatFields.remove(int(V.id))
	print("Flat fields tests: %d checks, %d failed" % [good + fails, fails])
	quit(1 if fails > 0 else 0)
