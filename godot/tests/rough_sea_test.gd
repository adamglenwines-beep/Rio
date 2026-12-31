extends SceneTree
## ROUGH1: which days are rough, who waits, and that nothing is lost (scripts/rough_sea.gd, the second reason in scripts/lie_off.gd). Rules only. Run from the repo root:
##   godot --headless --path godot -s tests/rough_sea_test.gd

var fails := 0
var checks := 0
const HOME := Vector2(0, 0)
const FAR := Vector2(900, 60)


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A field with only what the rules ask of it. calm = the berths behind a breakwall.
class Fld:
	var land := "island"
	var services := []
	var boats_node = null
	var calm := []
	var sailed := 0
	func calm_at(p: Vector2) -> String: return "calm" if calm.any(func(c): return (c as Vector2).distance_to(p) < 5.0) else "open"
	func town_calm(_t: int) -> String: return calm_at(HOME)
	func _route_course(r: Dictionary) -> PackedVector2Array: return r.course
	func founding_sails(v: Dictionary) -> void:
		if not Voyages.waits(v): sailed += 1


func _init() -> void:
	PlotField.land = "island"
	LieOff.ready()
	Coin.ready()
	SeaSpeed.ready()
	RealCarry.apply()
	RoughSea.ready()
	GameStart.ready()
	_days()
	_boats()
	_routes()
	_town()
	print("rough_sea_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


## One in autumn, one in winter, one in every second spring, none in summer, none at the beginning.
func _days() -> void:
	var per := int(RealCarry.cfg.seasons.per_season)
	var names: Array = RealCarry.cfg.seasons.names
	var firsts := {}
	for g in 40:
		RoughSea.from_save({"number": g * 977, "asked": []})
		var springs := 0
		var last := -9
		for n in 32:                                             # eight years
			var here := 0
			for w in per:
				var d := n * per + w + 1
				if RoughSea.rough(d):
					here += 1
					ok(d - last > 1, "never two days running (game %d, day %d)" % [g, d])
					last = d
					if n == names.find("Autumn"):
						firsts[w] = true
			match str(names[n % names.size()]):
				"Autumn", "Winter": ok(here == 1, "one in autumn, one in winter (game %d, season %d: %d)" % [g, n, here])
				"Summer": ok(here == 0, "none in summer")
				"Spring": springs += here
		ok(springs in [3, 4], "every second spring (%d in eight years)" % springs)
		ok(range(1, 9).all(func(d): return not RoughSea.rough(d)), "none in the first eight sunrises")
	ok(firsts.size() == per - 1, "not always the same week")
	RoughSea.reset()
	var was := range(1, 200).map(func(d): return RoughSea.rough(d))
	RoughSea.tomorrow()
	var kept = bytes_to_var(var_to_bytes(RoughSea.to_save()))
	RoughSea.reset()
	RoughSea.from_save(kept)
	ok(RoughSea.rough(RoughSea.day() + 1), "Rough sea tomorrow: also after loading")
	RoughSea.asked = {}
	ok(was == range(1, 200).map(func(d): return RoughSea.rough(d)), "loading changes no day")
	GameStart.now = {"sea": "none"}
	ok(range(1, 200).all(func(d): return not RoughSea.rough(d)), "a game without rough seas has none")
	GameStart.now = GameStart.usual()
	Records.today = 3
	RoughSea.asked = {4: true}
	ok(RoughSea.seen(0.1) == "" and RoughSea.seen(0.8) == "tomorrow" and RoughSea.seen(0.99) == "tomorrow", "seen coming from noon on, and all night")
	Records.today = 4
	ok(RoughSea.seen(0.0) == "today" and RoughSea.seen(0.9) == "today", "and all of that day")
	Records.today = 3
	var looks := []
	for i in 300:                                              # three days in a hundred steps each
		Records.today = 3 + i / 100
		looks.append(RoughSea.storm((i % 100) / 100.0))
	ok(looks[50] == 0.0 and looks[100] == 1.0 and looks[199] == 1.0 and looks[250] == 0.0 and range(1, 300).all(func(i): return absf(looks[i] - looks[i - 1]) < 0.2), "the sea gets up in the night before and goes down after, without a jump")
	Sea.storm = 0.0
	var usual := float(Calm.cfg.look.swell) if not Calm.cfg.is_empty() else 0.15
	var low := Sea.lift()
	Sea.storm = 1.0
	ok(low == 1.0 and Sea.lift() > 1.5 and is_equal_approx(Sea.lift() * usual / Sea.lift(), usual), "higher waves outside, the same water where nothing gets in")
	Sea.storm = 0.0
	Records.today = 3
	RoughSea.turning = 1
	ok(RoughSea.day() == 4 and RoughSea.rough(RoughSea.day()), "while a day ends the new one counts")
	RoughSea.turning = 0


## The two reasons to wait, one on top of the other.
func _boats() -> void:
	var f := Fld.new()
	Lighthouse.reset()
	Records.today = 20
	RoughSea.number = 0
	GameStart.now = {"sea": "none"}                              # (only the days asked for)
	RoughSea.asked = {21: true}
	ok(LieOff.opens(f, 0, 0.5, HOME) == 0.5, "today is calm")
	ok(LieOff.opens(f, 0, 0.97, HOME) == 2.0, "dark, then rough: it waits until both are over")
	ok(LieOff.opens(f, 0, 1.3, HOME) == 2.0, "rough water, no breakwall: until the next dawn")
	f.calm = [HOME]
	ok(LieOff.opens(f, 0, 0.97, HOME) == 1.0, "a breakwall only: it waits for daylight")
	ok(LieOff.opens(f, 0, 1.3, HOME) == 1.3, "a breakwall, by day: in it comes")
	Lighthouse._lit = {0: true}
	ok(LieOff.opens(f, 0, 0.97, HOME) == 0.97, "a breakwall and a lit lighthouse: at any hour")
	f.calm = []
	ok(LieOff.opens(f, 0, 0.97, HOME) == 0.97 and LieOff.opens(f, 0, 1.0, HOME) == 2.0, "a lighthouse only: in before the sea gets up, else a day later")
	RoughSea.asked = {21: true, 22: true}
	ok(LieOff.opens(f, 0, 1.5, HOME) == 3.0, "two such days: until the second is over")
	Lighthouse._lit = {}
	f.land = "valley"
	ok(RoughSea.opens(1.5, f, 0, HOME) == 1.5, "only on the island")
	f.land = "island"
	# a route's boat that lay off for the night, and the next day is rough: it lies there a day longer and comes in then
	RoughSea.asked = {21: true}
	var course := PackedVector2Array([HOME, Vector2(8, 0), Vector2(40, 5), Vector2(120, 10), FAR])
	var L := LieOff._look(course, "gozzo", [], [], func(_p): return true, func(_p): return 20.0, 3.0)
	var r := {"id": 1, "boat": "gozzo", "from": 0, "to": 1, "good": "wood", "sails": true, "course": course, "go": {"out_from": 0.05, "out_to": 0.4, "back_from": 0.5, "back_to": 0.93, "turns": 0.4, "late": 0.0, "lies": L}}
	Routes.list = [r]
	LieOff.dawn(f)
	Records.today = 21
	ok(is_equal_approx(float(r.go["in"]["in"][0]), 1.0) and LieOff.lies(r.go, 0.0) and LieOff.lies(r.go, 0.99), "it lies there all of the rough day")
	LieOff.look(f, 0.5 * LieOff._day())
	ok(LieOff.lies(r.go, 0.6), "and is not let in")
	LieOff.dawn(f)
	Records.today = 22
	ok(is_equal_approx(float(r.go["in"]["in"][0]), 0.0) and LieOff.doing(r.go, 0.0) == "in" and LieOff.ready_from(r.go) < 0.35, "at the next dawn it comes in")
	LieOff.dawn(f)
	ok(not r.go.has("in"), "and is home")
	# a breakwall is finished while it lies there
	r.go["lies"] = L.duplicate()
	r.go.lies.erase("in")
	Records.today = 20
	LieOff.dawn(f)
	Records.today = 21
	f.calm = [HOME]
	LieOff.look(f, 0.4 * LieOff._day())
	ok(absf(float(r.go["in"]["in"][0]) - 0.4) < 0.001, "calm water now: in it comes")
	f.calm = []
	# boats that would leave
	Routes.list = []
	Chart.trips = [{"id": 1, "isle": "x", "from": 0, "boat": "gozzo", "secs": 50.0, "gone": 0.0, "a": HOME, "b": FAR, "rough": true}]
	Voyages.list = [{"id": 1, "from": 0, "boat": "gozzo", "secs": 50.0, "gone": 0.0, "a": HOME, "b": FAR, "site": FAR, "fleet": 1, "rough": true}, {"id": 2, "from": 0, "boat": "gozzo", "secs": 50.0, "gone": 0.0, "a": HOME, "b": FAR, "site": FAR, "fleet": 1, "rough": true}]
	Chart.go(10.0)
	Voyages.go(10.0)
	RoughSea.look(f)
	ok(float(Chart.trips[0].gone) == 0.0 and Voyages.list.all(func(v): return float(v.gone) == 0.0) and f.sailed == 0, "nobody leaves a harbour that is not calm")
	Records.today = 22
	RoughSea.look(f)
	Chart.go(10.0)
	Voyages.go(10.0)
	ok(float(Chart.trips[0].gone) == 10.0 and Voyages.list.all(func(v): return float(v.gone) == 10.0) and f.sailed == 1, "the day after they set out, a fleet together")
	Chart.trips = []
	Voyages.list = []


## Routes: who stays in, and that load and coin are the same a day later.
func _routes() -> void:
	var f := Fld.new()
	Routes.reset()
	Routes.ready()
	var books := {0: {"id": 0, "purse": 100, "stock": {"wood": 60}}, 1: {"id": 1, "purse": 100, "stock": {}}}
	Records.today = 30
	RoughSea.asked = {30: true}
	var course := PackedVector2Array([HOME, FAR])
	var r := {"id": 1, "boat": "tartana", "from": 0, "to": 1, "good": "wood", "every": 1, "days": 0, "waiting": 0, "last": 0, "brought": 0, "log": [], "course": course}
	Routes.list = [r]
	for calm in [[], [HOME], [FAR]]:
		f.calm = calm
		ok(RoughSea.routes(f).has(1), "both ends must be calm (%s)" % str(calm))
	f.calm = [HOME, FAR]
	ok(RoughSea.routes(f).is_empty(), "calm at both ends: it sails")
	Routes.day(books, {0: {}, 1: {}}, {}, {"by_sea": true, "rough": {1: true}})
	ok(r.rough and not r.sails and not r.has("aboard") and int(books[0].stock.wood) == 60, "it stays in and its load is still the town's")
	Routes.day(books, {0: {}, 1: {}}, {}, {"by_sea": true, "rough": {}})
	var n := int(r.get("aboard", 0))
	ok(not r.rough and r.sails and n > 0 and int(books[0].stock.wood) + n == 60, "the day after it sails with it (%d)" % n)
	r["every"] = 3
	r.days = 2
	r.erase("aboard")
	Routes.day(books, {0: {}, 1: {}}, {}, {"by_sea": true, "rough": {1: true}})
	Routes.day(books, {0: {}, 1: {}}, {}, {"by_sea": true, "rough": {}})
	ok(r.sails, "one that sails every third day goes the day after, not three days later")
	Routes.list = []


## A town of ten families on a rough day: nobody fishes, everybody eats what he has at home, and the day after there is fish again.
func _town() -> void:
	Trades.ready()
	LiveFish.reset()
	LiveFish.ready()
	NewTime.ready()
	Records.today = 40
	RoughSea.asked = {42: true}
	var T := LiveFish.blank(40)
	var caught := []
	for d in range(40, 46):
		Records.today = d
		var P := {"landings": [], "links": [], "shoppers": [], "carriers": {"mule": 0, "cart": 0, "porter": 2}, "places": ["stall:0"], "fallback": {}}
		for h in 3:                                              # three fishing houses, seven others
			P.landings.append({"house": "h%d" % h, "at": Vector2(h * 5, 0), "n": 3, "own": ["h%d/0" % h], "to": "stall:0", "park": "anchor", "row": 0.0, "eff": 40.0, "hour": 9.0 + 0.3 * h})
		for k in 7:
			P.shoppers.append({"fam": "s%d/0" % k, "stall": "stall:0", "eff": 30.0, "first": true, "options": [{"stall": "stall:0", "eff": 30.0, "good": "fish"}]})
		RoughSea.calls_off(P)
		var before := int(T.count.caught)
		LiveFish.new_day(T, d, P)
		ok((T.hungry as Dictionary).is_empty() and (T.fed as Dictionary).size() == 10, "sunrise %d: all ten families eat (%d, hungry %s)" % [d, (T.fed as Dictionary).size(), str((T.hungry as Dictionary).keys())])
		LiveFish.advance(T, 30.0)
		caught.append(int(T.count.caught) - before)
	ok(caught[2] == 0 and caught[1] > 0 and caught[3] == caught[1], "no catch on the rough day, the usual one before and after (%s)" % str(caught))
	ok(RoughSea.boat_home(false, 0.3) == false, "the boats are out again")
	Records.today = 42
	ok(RoughSea.boat_home(false, 0.3) and not RoughSea.boat_home(true, 0.9), "home on the rough day; who fishes at night goes by the morning he comes home on")
	Records.today = 41
	ok(not RoughSea.boat_home(false, 0.9) and RoughSea.boat_home(true, 0.9), "so he stays in the evening before")
	LiveFish.reset()
