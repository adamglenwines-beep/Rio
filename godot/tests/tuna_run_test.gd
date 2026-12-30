extends SceneTree
## TUNA1 (30 Dec 2026): the tuna run: which weeks, how much, never less than on other days, nothing at all in a town without a tartana, and its line in the town's book.
##   godot --headless --path godot -s tests/tuna_run_test.gd

const T := preload("res://scripts/trades.gd")
const H := preload("res://scripts/households.gd")
var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func town_of(n: int, homes := 60) -> Dictionary:
	var pts := []
	var ys := []
	for i in 901:
		pts.append(Vector2(i, 0.0))
		ys.append(0.0)
	var t := {"lanes": [{"pts": pts, "ys": ys}], "houses": [{"id": "fish", "at": Vector2(10, 4), "y": 0.0, "home_floors": n, "function": "fishing"}], "services": [{"kind": "fish_stall", "at": Vector2(30, -3), "y": 0.0}]}
	for i in homes:
		t.houses.append({"id": "h%d" % i, "at": Vector2(30 + i * 2, 4), "y": 0.0, "home_floors": 1, "function": "home"})
	return t


func _initialize() -> void:
	T.ready()
	H.ready()
	RealCarry.ready()
	RealCarry.on = true
	TunaRun.mode = "year"
	# 1. the weeks
	var got := []
	for d in range(1, 17):
		got.append(TunaRun.each(d))
	ok(got == [0, 10, 15, 15, 10, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], "spring weeks 2, 3, 4 and summer week 1: %s" % str(got))
	ok(TunaRun.each(0) == 0 and range(1, 17).all(func(d): return TunaRun.each(d + 16) == got[d - 1]), "the same every year")
	ok(TunaRun.usual() == 5 and TunaRun.words("tip", 3) == "The tuna are here: a tartana brings 15 a day, not 5.", "what is said: " + TunaRun.words("tip", 3))
	# 2. the day's sum
	var hh := H.new()
	for n in [1, 2]:
		ok(T.work(town_of(n).merged(TunaRun.for_day(3)), hh) == T.work(town_of(n), hh), "a town with %d families of fishers and no tartana: all as before" % n)
	for n in [3, 4]:
		var boats: int = n - 2
		var a: Dictionary = T.work(town_of(n), hh)
		var b: Dictionary = T.work(town_of(n).merged(TunaRun.for_day(3)), hh)
		ok(int(a.goods.tuna.caught) - int(a.goods.tuna.own) == 5 * boats and int(b.goods.tuna.caught) - int(b.goods.tuna.own) == 15 * boats, "%d tartanas: %d a day, %d in the best week" % [boats, int(a.goods.tuna.caught) - n, int(b.goods.tuna.caught) - n])
		ok(a.goods.fish == b.goods.fish and a.had.fish.size() == b.had.fish.size() and b.had.tuna.size() > a.had.tuna.size(), "the fish are as they were")
		ok(T.work(town_of(n).merged(TunaRun.for_day(6)), hh) == a, "out of the weeks: all as before")
		var why: Array = b.why.filter(func(y): return y.reason == "tuna_run")
		ok(why.size() == 1 and bool(why[0].soft) and str(why[0].words) == "The tuna are here: 15 a tartana, not 5" and a.why.all(func(y): return y.reason != "tuna_run"), "Production says why, in those weeks only")
		# the plan at dawn is made from the sum of the evening before
		ok(TunaRun.more(a, "fish", 6) == 0 and TunaRun.more(a, "fish", 2) == 5 * boats and TunaRun.more(b, "fish", 3) == 0 and TunaRun.more(b, "fish", 5) == -5 * boats and TunaRun.more(b, "fish", 6) == -10 * boats and TunaRun.more(b, "h1", 6) == 0, "from one week to the next")
	# 3. never less, and the switches
	var W: Dictionary = TunaRun.C().weeks
	W.Spring["2"] = 3
	ok(TunaRun.each(2) == 0 and TunaRun.for_day(2).is_empty() and int(T.fleet_of("fishing", 4, 4, {"tuna": 3}).extra.tuna) == 10, "a smaller number than the everyday one changes nothing")
	W.Spring["2"] = 10
	TunaRun.next_mode()
	ok(TunaRun.mode == "always" and range(1, 17).all(func(d): return TunaRun.each(d) == 15), "every week")
	TunaRun.next_mode()
	ok(TunaRun.mode == "off" and range(1, 17).all(func(d): return TunaRun.each(d) == 0), "off")
	TunaRun.next_mode()
	RealCarry.on = false
	ok(TunaRun.mode == "year" and TunaRun.each(3) == 0, "no seasons without Real carrying")
	RealCarry.on = true
	_book()
	print("Tuna run tests: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## 4. the town's book: once a year, the first week with a catch; and what it says.
func _book() -> void:
	TownBook.ready()
	var B := TownBook._blank()
	var said := []
	for d in range(1, 16 * 7 + 1):
		var F := {"tuna_run": 30 if TunaRun.each(d) > 0 and d > 3 else 0}
		var news := []
		TownBook._tuna(B, F, d, news)
		for e in TownBook._write(B, d, news):
			said.append([d, e.text])
	ok(said.map(func(s): return s[0]) == [4, 18, 34, 50, 66, 82, 98], "once a year, in its first week: %s" % str(said.map(func(s): return s[0])))
	ok(str(said[0][1]) == "The tuna came past. 30 were brought in this week." and said.slice(1).all(func(s): return "30 were brought in" in s[1]), str(said))
	ok(range(2, 7).all(func(i): return said[i][1] != said[i - 1][1]), "never the same words two years running")
	var C := TownBook._blank()                                   # a full week: the next one of the run is tried
	var n1 := []
	TownBook._tuna(C, {"tuna_run": 10}, 2, n1)
	C.entries = [{"week": 2, "kind": "x"}, {"week": 2, "kind": "x"}]
	ok(TownBook._write(C, 2, n1).is_empty(), "no room in a full week")
	var n2 := []
	TownBook._tuna(C, {"tuna_run": 15}, 3, n2)
	ok(TownBook._write(C, 3, n2).size() == 1, "so it is told a week later")
