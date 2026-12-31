extends SceneTree
## WINTER1: dark earlier in winter, later in summer (scripts/day_length.gd), and what goes by it. Rules only. Run from the repo root:
##   godot --headless --path godot -s tests/day_length_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func near(a: float, b: float, by := 0.0001) -> bool:
	return absf(a - b) <= by


class Fld:
	var land := "island"
	func town_calm(_t: int) -> String: return "calm"          # (ROUGH1: only the dark is looked at here, so no rough day holds a boat)


func _init() -> void:
	DayLength.ready()
	Coin.ready()
	ok(DayLength.evening(2) == 0.0 and DayLength.evening(14) == 0.0 and DayLength.light(17.3, 14) == 17.3 and not RealCarry.on, "without Real carrying there are no seasons, and asking does not switch it on")
	RealCarry.on = true
	RealCarry.apply()
	Records.today = 1
	# ---- the year, week by week: spring 1 to 4, summer 5 to 8, autumn 9 to 12, winter 13 to 16
	var year := range(1, 17).map(func(d): return DayLength.evening(d))
	print("Sunset, week by week: ", range(1, 17).map(func(d): return DayLength.sunset_words(d)))
	ok(year.slice(4, 8).all(func(x): return x == 1.5) and year.slice(12, 16).all(func(x): return x == -1.5), "an hour and a half later all summer, and as much earlier all winter")
	ok(near(year[0] + year[1] + year[2] + year[3], 0.0) and near(year[8] + year[9] + year[10] + year[11], 0.0), "spring and autumn lie between: as before on the whole")
	var most := 0.0
	for i in 16:
		most = maxf(most, absf(year[(i + 1) % 16] - year[i]))
		ok(year[i] == DayLength.evening(i + 17) and year[i] == DayLength.evening(i + 161), "week %d: the same every year" % (i + 1))
	ok(most <= 0.61, "never more than 36 minutes from one week to the next (%.2f)" % most)
	# ---- the light of an hour
	for d in range(1, 17):
		var off: float = year[d - 1]
		ok(near(DayLength.light(18.0 + off, d), 18.0) and DayLength.light(6.0, d) == 6.0 and near(DayLength.light(12.0, d), 12.0) and DayLength.light(9.3, d) == 9.3, "week %d: the sun sets at its hour; mornings and noon stay" % d)
		var last := -1.0
		var fine := true
		var back := true
		for i in range(0, 2400):
			var h := 6.0 + i * 0.01
			var l := DayLength.light(h, d)
			fine = fine and l > last and (last < 0.0 or l - last < 0.02)
			last = l
			back = back and near(DayLength.clock(l, d), h) and near(fposmod(DayLength.light(fposmod(h, 24.0), d), 24.0), fposmod(l, 24.0))
		ok(fine and near(last, 30.0, 0.02), "week %d: the light goes on evenly from one sunrise to the next" % d)
		ok(back, "week %d: clock() is the way back, and an hour past midnight is the same written either way" % d)
	ok(near(DayLength.light(30.0, 13), 30.0) and near(DayLength.light(30.0, 13), DayLength.light(6.0, 14) + 24.0), "from one season into the next the light does not jump")
	# ---- the windows' lamps
	for d in [6, 14, 2]:
		var off: float = DayLength.evening(d)
		ok(near(DayLength.window(17.5 + off, d), 17.5) and near(DayLength.window(18.7 + off, d), 18.7), "week %d: they are lit with the dark" % d)
		ok(range(0, 60).all(func(i): return DayLength.window(21.0 + i * 0.1, d) == 21.0 + i * 0.1) and DayLength.window(5.2, d) == 5.2, "week %d: put out, and lit in the morning, by the clock" % d)
		var last := 0.0
		var fine := true
		for i in range(0, 2400):
			var h := DayLength.window(6.0 + i * 0.01, d)
			fine = fine and h > last
			last = h
		ok(fine, "week %d: never backwards" % d)
	var hours: Dictionary = DayLength.cfg.hours.duplicate()    # the guide says: up to 2
	DayLength.cfg.hours = {"Summer": 2.0, "Winter": -2.0}
	DayLength._kept = []
	var was := 0.0
	var on := true
	for i in range(0, 2400):
		var h := DayLength.window(6.0 + i * 0.01, 6)
		on = on and h > was and (was == 0.0 or h - was < 0.1)
		was = h
	ok(on and near(DayLength.window(20.7, 6), 18.7), "two hours later: still no jump")
	DayLength.cfg.hours = hours
	DayLength._kept = []
	# ---- LH1: the boats that wait for daylight
	LieOff.ready()
	Lighthouse.reset()
	var f := Fld.new()
	var part := func(h: float) -> float: return NewTime.real_at(h) / float(Coin.cfg.rent.every_seconds)
	for c in [[14, 16.5], [6, 19.5]]:
		Records.today = c[0]
		ok(near(DayLength.dark_from(), part.call(c[1])), "day %d: dark from %.1f on" % c)
		ok(LieOff.opens(f, 0, part.call(c[1] - 0.1)) == part.call(c[1] - 0.1) and LieOff.opens(f, 0, part.call(c[1] + 0.1)) == 1.0, "day %d: a boat waits from then on" % c[0])
	Records.today = 12                                         # the last week of autumn: tomorrow it is winter
	ok(LieOff.opens(f, 0, part.call(16.8)) == part.call(16.8) and LieOff.opens(f, 0, 1.0 + part.call(16.8)) == 2.0, "tomorrow's evening goes by tomorrow's sun")
	DayLength.mode = "same"
	ok(DayLength.dark_from() == float(Coin.cfg.day.night_from) and range(1, 17).all(func(d): return DayLength.evening(d) == 0.0), "always the same: as before, to the last digit")
	# ---- what stays with the clock
	DayLength.mode = "winter"
	ok(LiveFish.day_time(17.5) and not LiveFish.day_time(18.1), "working hours stay as they are")
	ok(DayLength.evening(6) == -1.5, "the button: every day as in winter")
	# ---- the town's window: the same light every season
	DayLength.mode = "seasons"
	var r := {"hour": 16.0, "from": 6, "pics": []}
	ok(near(DayLength.light(TownWindow.hour_on(r, 14), 14), DayLength.light(16.0, 6)) and near(TownWindow.hour_on(r, 7), 16.0), "a window chosen in summer has the same light in winter")
	for i in 4:
		DayLength.next_mode()
	ok(DayLength.mode == "seasons" and not "%" in DayLength.button_words(), "the button goes round (%s)" % DayLength.button_words())
	print("Day length: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
