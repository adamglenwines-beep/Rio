extends SceneTree
## N17: the rules of a terrace that is being built (scripts/terraces.gd begin, grow, finish; scripts/terrace_work.gd), on the real island.
##   godot --headless --path godot -s tests/terrace_work_test.gd
var fails := 0
var good := 0
const AT := Vector2(84, 20)


func ok(what: String, yes: bool, more := "") -> void:
	if yes:
		good += 1
	else:
		fails += 1
		print("FAIL: %s %s" % [what, more])


## A planned wall from `a` to `b` metres along the height line nearest `at`.
func plan(a: float, b: float, at := AT) -> Dictionary:
	var mid := Terraces.snap(at)
	var from := Terraces.run(mid, a > 0.0, absf(a))[-1]
	var to := Terraces.run(mid, b > 0.0, absf(b))[-1]
	return Terraces.Draft.new(from, Callable(), mid.K).to(to)


func heights(r := 34.0, step := 0.71) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var n := int(2.0 * r / step)
	for iz in n:
		for ix in n:
			out.append(PlotField.height(AT.x - r + ix * step, AT.y - r + iz * step))
	return out


func higher(a: PackedFloat32Array, b: PackedFloat32Array) -> bool:      # is no spot of a over b?
	for i in a.size():
		if a[i] > b[i] + 1e-4:
			return false
	return true


func _init() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	Terraces.ready()
	Households.ready()
	Coin.ready()
	var bare := heights()
	var P := plan(-14.0, 14.0)
	ok("there is room for the wall", P.ok, str(P.get("why")))
	var made := Terraces.add(P)
	var whole := heights()
	Terraces.remove(made.id)
	# ---- all of its stone is there
	var w := Terraces.begin(P, {"town": 3, "next_crop": "vines", "site": HarbourSite.begin({"stone": int(P.stone)})})
	HarbourSite.lay_from(w.site, 0.0)
	ok("begun: the hill is as it was", heights() == bare)
	ok("it is under way", Terraces.at_work and Terraces.under_way(w))
	ok("it stands beside its first end", (w.at as Vector2).distance_to(w.line[0]) < 4.0 or (w.at as Vector2).distance_to(w.line[-1]) < 4.0)
	ok("it wants all of its stone", int(HarbourSite.wants(w.site).stone) == int(P.stone))
	var mid := Terraces.at_length(w.line, Terraces.lengths(w.line), float(w.len) * 0.5)
	var flat := mid + Terraces.grad(0, mid).normalized() * 3.0
	ok("its ground is taken from the first day", Terraces.on_works(flat) and Terraces.wall_at(flat).get("id", -1) == w.id)
	ok("no other wall runs through it", str(Terraces.Draft.new(Terraces.snap(AT).at).why) == "wall_works")
	ok("in words", Terraces.word("wall_works") != "" and not Terraces.word("wall_works").begins_with("a wall_"))
	var share := 0.0
	var before := bare
	for part: float in [0.25, 0.5, 0.75]:
		Terraces.grow(w, part)
		var now := heights()
		ok("%d%% of its ground: higher than before, not over the finished wall" % int(part * 100), higher(before, now) and higher(now, whole) and now != before)
		before = now
	ok("only what changed is told to the drawing", Terraces.new_ground[-1].size() == 3 and (Terraces.new_ground[-1][1] as Rect2i).get_area() < (w.box as Rect2i).grow(1).get_area())
	var part_way := heights()
	Terraces.as_finished(w, func() -> void: ok("as it will be: the finished wall", heights() == whole))
	ok("and then as it is again", heights() == part_way)
	ok("nobody works there", not Terraces.workable(w) and Terraces.grounds("vines").is_empty() and str(w.crop) == "")
	# ---- saved in the middle and read again
	w.site.stone = 4
	var kept := var_to_str(Terraces.to_save())
	Terraces.reset()
	ok("a new game has none", heights() == bare and not Terraces.at_work)
	Terraces.from_save(str_to_var(kept))
	w = Terraces.walls[0]
	ok("read again: the same ground", heights() == part_way)
	ok("... and as much of its stone", Terraces.under_way(w) and int(w.site.stone) == 4 and str(w.next_crop) == "vines" and int(w.town) == 3)
	# ---- how the work goes
	ok("half of its stone: half of it", absf(HarbourSite.share(w.site) - 4.0 / int(w.site.price.stone)) < 1e-6)
	w.site.stone = int(w.site.price.stone)
	TerraceTool.all_in(w)
	ok("all of it: the masons still lay it", w.has("laying") and Terraces.under_way(w) and not HarbourSite.is_one(w))
	var B := TerraceWork.cfg()
	ok("in %.0f s" % float(w.laying.secs), float(w.laying.secs) <= float(B.whole_secs[1]) and float(w.laying.secs) > 5.0)
	w.laying.was = 0.0
	w.laying.secs = 100.0
	var last := -1.0
	var up := -1.0
	for k in 11:
		w.laying.t0 = HarbourSite.now() - k * 9.9
		var N := TerraceWork.now(w)
		var r := TerraceWork.raised(w)
		ok("the masons go on (%d)" % k, float(N[0]) > last and r >= up and r < 1.0, "%.2f, %.2f" % [N[0], r])
		ok("the ground is never ahead of them (%d)" % k, r * (float(w.len) + Terraces.TAPER) <= float(N[0]) + 0.01)
		last = N[0]
		up = r
	ok("not finished before its time", not TerraceWork.done(w))
	w.laying.t0 = HarbourSite.now() - 101.0
	ok("then it is", TerraceWork.done(w))
	var D := Terraces.finish(w)
	ok("finished: exactly the wall that is built at once", heights() == whole)
	ok("planted now", str(D.wall.crop) == "vines" and not Terraces.at_work and Terraces.walls.size() == 1)
	# ---- a piece joined on
	var P2 := plan(14.0, 28.0)
	if not P2.ok:
		P2 = plan(-14.0, -28.0)
	ok("it can be made longer", P2.ok, str(P2.get("why")))
	var on_ := Terraces.joins(P2)
	ok("it would be joined", on_.size() == 1)
	var old: Dictionary = Terraces.walls[0]
	var w2 := Terraces.begin(P2, {"town": 3, "next_crop": "vines", "laying": {"was": 0.0, "t0": 0.0, "secs": 10.0}, "paid": int(P2.stone)})
	ok("the old one stands meanwhile, planted", heights() == whole and is_same(Terraces.wall(old.id), old) and str(old.crop) == "vines")
	ok("only the new piece is under way", float(w2.len) < float(P2.long) + 4.0 * Terraces.TAPER + 1.0, "%.1f of %.1f" % [w2.len, P2.long])
	Terraces.as_finished(w2, func() -> void: 
		var now := heights()
		var most := 0.0
		var n := 0
		for i in now.size():
			most = maxf(most, whole[i] - now[i])
			n += 1 if whole[i] > now[i] + 1e-4 else 0
		ok("the two together are higher", most < 0.01, "%d spots, up to %.3f m lower" % [n, most]))
	D = Terraces.finish(w2)
	var both := heights()
	ok("one wall now, with the number of the old one", Terraces.walls.size() == 1 and D.wall.id == old.id and D.were.size() == 1)
	ok("both are paid", int(D.wall.paid) == int(P2.stone) + int(old.paid))
	Terraces.put_back(D.wall, D.were)
	ok("taken back: the old one alone", heights() == whole and both != whole)
	Terraces.add(P2, {"town": 3, "crop": "vines"})
	ok("as if it had been built at once", heights() == both)
	# ---- a day of two sites
	Terraces.reset()
	w = Terraces.begin(P, {"town": 0, "site": HarbourSite.begin({"stone": 7})})
	var came := HarbourSite.day([w.site], {"stone": 5}, {"stone": 5, "wood": 0}, func(_s, _g, n): return n, ["terrace wall"])
	ok("what the town can spare comes to it", int(came[0].stone) == 5)
	ok("its card", HarbourSite.card(w.site, "terrace wall", "Cala", "rest").ends_with("rest"))
	# ---- the drawing knows which stone is whose
	ok("the walls' shader leaves out what is not laid", TerraceLaying._shader().code.count("lay_front") >= 3)
	var c: PackedFloat32Array = TerraceLaying._mesh(0).surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]
	var stones := 0
	for i in range(2, c.size(), 3):
		stones += int(c[i])
	ok("a stretch's stones have their middles", stones > c.size() / 3 / 2, "%d of %d" % [stones, c.size() / 3])
	print("Terrace works: %d checks, %d failed" % [good + fails, fails])
	quit(1 if fails > 0 else 0)
