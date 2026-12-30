extends SceneTree
## GROW1 (30 Dec 2026): trees that take years (scripts/terraces.gd, trades.gd; numbers in data/terraces.json crops): how long each takes and what it bears meanwhile, what happens to the age when a terrace is
## changed, and what its family does until then.
##   godot --headless --path godot -s tests/grow_test.gd
var fails := 0
var good := 0
const AT := Vector2(84, 20)
const HOME := Vector2(94, 20)

func ok(what: String, yes: bool, more := "") -> void:
	if yes:
		good += 1
	else:
		fails += 1
		print("FAIL: %s %s" % [what, more])


func plan_at(at: Vector2, long: float) -> Dictionary:
	var mid := Terraces.snap(at)
	return Terraces.Draft.new(Terraces.run(mid, false, long * 0.5)[-1], Callable(), mid.K).to(Terraces.run(mid, true, long * 0.5)[-1])


func line(a: float, b: float) -> Dictionary:
	var mid := Terraces.snap(AT)
	return Terraces.Draft.new(Terraces.run(mid, a > 0.0, absf(a))[-1], Callable(), mid.K).to(Terraces.run(mid, b > 0.0, absf(b))[-1])


## Built as the game builds one: begun, and planted when its last stone lies.
func built(plan: Dictionary, crop: String) -> Dictionary:
	return Terraces.finish(Terraces.begin(plan, {"town": 0, "next_crop": crop, "laying": {}})).wall


func near() -> Dictionary:
	return PlotField.near_dists(HOME)


func _init() -> void:
	PlotField.land = "island"
	PlotField.hill = true
	Island.ready()
	PlotField.valley_parts(0.0, 0.0)
	Terraces.ready()
	Trades.ready()
	Uses.ready()
	Fertility.everywhere = true
	for s in Island.isles:
		s.cfg.resources = (s.cfg.resources as Array).filter(func(r): return not Terraces.is_crop(str(r.kind)))
	_years()
	_ages()
	_family()
	_kept()
	Terraces.reset()
	Records.today = 0
	print("Trees that take years: %d checks, %d failed" % [good, fails])
	quit(0 if fails == 0 else 1)


## Adam's three times, sunrise by sunrise.
func _years() -> void:
	ok("a year is 16 sunrises", Terraces.year() == 16, str(Terraces.year()))
	for t in [["lemons", "lemon_grower", 16, 16], ["olives", "olive_grower", 32, 32], ["vines", "winemaker", 16, 48]]:
		Terraces.reset()
		Records.today = 5
		built(plan_at(AT, 30.0), t[0])
		var first := -1
		var all := -1
		var gives := []
		var size := 0.0
		var grew := true
		for d in range(0, 60):
			Records.today = 5 + d
			var n := near()
			var w: Dictionary = Terraces.walls[0]
			var g := Terraces.growth(t[0], w.since)
			grew = grew and float(g.size) >= size
			size = g.size
			var works := not Trades.no_ground(t[1], n)
			var each := Trades.supplies(t[1], n) if works else 0
			if works != Trades.growing(t[1], n).is_empty():
				ok("%s, %d: he works there or waits for it" % [t[0], d], false)
			if first < 0 and each > 0:
				first = d
			if all < 0 and works and Fertility.harvest(t[0], n) >= 1.0:
				all = d
			if d % 16 == 8:
				gives.append(each)
			if not works and int(Trades.growing(t[1], n).left) != int(t[2]) - d:
				ok("%s, %d: how long it still takes" % [t[0], d], false, str(Trades.growing(t[1], n)))
		ok("%s bear first after %d sunrises" % [t[0], t[2]], first == t[2], str(first))
		ok("%s bear all after %d" % [t[0], t[3]], all == t[3], str(all))
		ok("%s grow, and end full grown" % t[0], grew and size == 1.0)
		print("  %s: a family's harvest a day, half way through each year: %s" % [t[0], gives])
		if t[0] == "vines":
			ok("vines: a third, two thirds, all", gives[0] == 0 and absf(gives[1] * 3.0 - gives[3]) <= 2.0 and absf(gives[2] * 1.5 - gives[3]) <= 1.5, str(gives))
	Terraces.reset()
	Records.today = 0
	Terraces.from_save({"next": 2, "walls": [{"id": 1, "isle": str(Island.isles[0].name), "K": plan_at(AT, 30.0).K, "line": plan_at(AT, 30.0).line, "built": 1.0, "crop": "vines", "paid": 0, "site": {}, "town": 0}]})
	ok("a terrace of a save from before is full grown", Terraces.walls.size() == 1 and not Terraces.young(Terraces.walls[0]) and Fertility.harvest("vines", near()) == 1.0)


## A terrace that is changed.
func _ages() -> void:
	Terraces.reset()
	Records.today = 10
	var w := built(line(-14.0, 4.0), "lemons")
	Records.today = 30                                         # (grown since 26)
	ok("grown", not Terraces.young(w) and not Terraces.fields(w).is_empty())
	var n0 := Terraces.fields(w).size()
	# made longer: the old piece goes on bearing, the new one begins
	var one := built(line(4.0, 26.0), "lemons")
	ok("made longer: one wall, its old piece bears on", Terraces.walls.size() == 1 and Terraces.fields(one).size() >= n0 and Terraces.young(one), str(Terraces._fields(one)))
	ok("and the new piece does not yet", Terraces._fields(one).size() > Terraces.fields(one).size() and int(Terraces.growing(one).left) == 16 and bool(Terraces.growing(one).part))
	var sizes := Terraces.rows(one).map(func(t): return Terraces.size_at(one, t.at))
	ok("large trees beside small ones", sizes.has(1.0) and sizes.min() < 0.5, str(sizes))
	var saved := Terraces.to_save()
	Terraces.from_save(bytes_to_var(var_to_bytes(saved)))
	one = Terraces.walls[0]
	ok("saved and loaded: the same ages", Terraces.rows(one).map(func(t): return Terraces.size_at(one, t.at)) == sizes)
	# another crop, and back the same day
	Terraces.set_crop(one.id, "vines")
	ok("replanted: from the beginning, everywhere", Terraces.fields(one).is_empty() and Terraces.growing(one).left == 16)
	Terraces.set_crop(one.id, "")
	Terraces.set_crop(one.id, "lemons")
	ok("put back the same day: the old trees are there again", Terraces.rows(one).map(func(t): return Terraces.size_at(one, t.at)) == sizes, str(one.since))
	Terraces.set_crop(one.id, "vines")
	Records.today = 31
	Terraces.set_crop(one.id, "lemons")
	ok("put back a day later: new trees", Terraces.fields(one).is_empty() and int(one.since) == 31)
	# higher: the same trees
	Records.today = 40
	var up := Terraces.begin_again(one, plan_at(AT, 20.0).merged({"high": 3.2}, true), {"laying": {}})
	one = Terraces.finish(up).wall
	ok("made higher: the same trees", int(one.since) == 31 and str(one.crop) == "lemons")
	Terraces.remove(one.id)
	one = built(line(-14.0, 4.0), "lemons")
	ok("taken away and laid again: new trees", int(one.since) == 40 and Terraces.fields(one).is_empty())
	Records.today = 0
	Terraces.reset()


## What its family does until then: it may take the work, brings nothing, and carries for the town.
func _family() -> void:
	Terraces.reset()
	Records.today = 0
	built(plan_at(AT, 30.0), "lemons")
	Records.today = 7
	var n := near()
	ok("he may become a lemon grower before they bear", Trades.can("lemon_grower", INF, n) == "")
	ok("and is told how long", Trades.growing_words("lemon_grower", n).contains("9 sunrises"), Trades.growing_words("lemon_grower", n))
	ok("nothing is promised", Trades.supplies("lemon_grower", n) == 0)
	var houses := [{"id": "a", "at": HOME, "y": 0.0, "home_floors": 2, "level": 2, "function": "lemon_grower", "near": n}, {"id": "b", "at": HOME, "y": 0.0, "home_floors": 1, "level": 1, "function": "home", "near": n}]
	var hh := Households.new()
	var out := Trades.work({"houses": houses, "services": [], "lanes": [], "piazzas": [], "carry": {"mules": 0, "carts": 0, "queue": {}}}, hh)
	ok("his two families carry with the one without a trade", int(out.carry.porters) == 3, str(out.get("carry")))
	ok("no lemons are made", (out.makers as Array).is_empty() and not out.idle.has("lemon_grower"), str(out.makers))
	var why: Array = out.why.filter(func(y): return y.id == "a")
	ok("and it says why, without alarm", why.size() == 1 and why[0].reason == "growing" and why[0].soft and int(why[0].sunrises) == 9, str(why))
	var shop := {"kind": "lemon_stall", "at": HOME + Vector2(4, 3), "y": 0.0}
	var lane := {"pts": PackedVector2Array([HOME + Vector2(-20, 2), HOME + Vector2(20, 2)]), "cum": PackedFloat32Array([0.0, 40.0]), "width": 2.5}
	out = Trades.work({"houses": houses, "services": [shop], "lanes": [lane], "piazzas": [], "carry": {"mules": 0, "carts": 0, "queue": {}}}, hh)
	var bare: Array = out.why.filter(func(y): return y.reason == "nothing_to_sell")
	ok("his stall says how long, and is no alarm", bare.size() == 1 and bare[0].get("soft", false) and bare[0].words.contains("9 sunrises"), str(out.why))
	Records.today = 16
	houses[0].near = near()
	out = Trades.work({"houses": houses, "services": [], "lanes": [], "piazzas": [], "carry": {"mules": 0, "carts": 0, "queue": {}}}, hh)
	ok("after a year he picks, and no longer carries", int(out.carry.porters) == 1 and not (out.why as Array).any(func(y): return y.reason == "growing"), str(out.why))
	Records.today = 0


## Two terraces in reach: he goes where most is to be picked.
func _kept() -> void:
	ok("green ground before yellow, half before a third, near before far", Fertility.rank("vines", 60.0, 1.0) < Fertility.rank("vines", 1.0, 0.5) and Fertility.rank("vines", 60.0, 0.5) < Fertility.rank("vines", 40.0, 0.34) + 23.0
		and Fertility.rank("vines", 69.0, 0.17) < Fertility.rank("vines", 71.0, 1.0))
	ok("the picture knows an age by what is left", Terraces.age_at("vines", {"bears": 0.34, "left": 5}) == 27 and Terraces.age_at("olives", {"bears": 0.0, "left": 20}) == 12)
