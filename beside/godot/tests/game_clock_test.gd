extends SceneTree
## U1: the game's clock (scripts/game_clock.gd): the rules go by it in the same steps at 1x, 5x and 10x, however long the frames take.
##   godot --headless --path godot -s tests/game_clock_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


## The rules' steps of so many days at this speed: ["day/moment/seconds", ...]. frame: () -> how long the next real frame takes; wait: () -> do the
## rules wait in this frame (the town is still being drawn)?
func steps(days: int, speed: String, frame: Callable, wait := Callable(), from := 0.0) -> Array:
	Growth.speed = speed
	Coin.clock = from
	GameClock.from_save(0.0)
	var out := []
	var day := 0
	var guard := 0
	while day < days and guard < 400000:
		guard += 1
		var was := Coin.clock
		GameClock.go(float(frame.call()))
		var holds: bool = wait.is_valid() and bool(wait.call())
		while not holds:
			var st := GameClock.next()
			if st.is_empty():
				break
			if st.day_ends:
				day += 1
			out.append("%d/%.3f/%.3f" % [day, Coin.clock, float(st.seconds)])
			if day >= days:
				break
		GameClock.done()
		if holds and Coin.clock < was - 0.0001:
			ok(false, "while the rules wait the clock does not begin a new day (%.2f after %.2f)" % [Coin.clock, was])
	return out


func _init() -> void:
	Play.ready()
	Coin.ready()
	RealCarry.ready()
	var S: Dictionary = GameUI.cfg.get("speed", {}) if not GameUI.cfg.is_empty() else JSON.parse_string(FileAccess.get_file_as_string("res://data/ui.json")).speed
	ok(S.order == ["paused", "slow", "fast", "fastest"], "four buttons")
	var is_now: Array = (S.order as Array).map(func(id): return GameClock.times(str(id)))
	ok(is_now == [0.0, 1.0, 5.0, 10.0], "paused, 1x, 5x and 10x (%s)" % str(is_now))
	for id in S.order:
		ok(S.words.has(id) and S.tips.has(id), "%s has its word and its tip" % id)
	var day := GameClock.day()
	var step := GameClock.step()
	var one := steps(3, "slow", func(): return 1.0 / 60.0)
	ok(one.size() == 3 * int(ceil(day / step - 0.0001)), "a day of %.0f seconds has a step at every %.2f: %d in three days" % [day, step, one.size()])
	ok(one[0] == "0/%.3f/%.3f" % [step, step] and str(one[one.size() - 1]).begins_with("3/0.000/"), "from the first step of a day to its end (%s ... %s)" % [one[0], one[-1]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var uneven := func(): return rng.randf_range(0.004, 0.133)
	for sp in ["slow", "fast", "fastest"]:
		ok(steps(3, sp, uneven) == one, "%s, uneven frames: the same steps" % sp)
		ok(steps(3, sp, uneven, func(): return rng.randf() < 0.3) == one, "%s, with the rules waiting now and then until the town is drawn: the same steps" % sp)
	# a day whose length is not a whole number of steps
	var every: float = Coin.cfg.rent.every_seconds
	Coin.cfg.rent.every_seconds = 20.3
	var odd := steps(2, "slow", func(): return 0.05)
	var sum := 0.0
	for s in odd:
		sum += float(str(s).get_slice("/", 2))
	ok(absf(sum - 40.6) < 0.01, "the steps of a day add up to the day (%.2f)" % sum)
	ok(steps(2, "fastest", uneven) == odd, "and are the same at 10x")
	Coin.cfg.rent.every_seconds = every
	# paused
	Growth.speed = "paused"
	Coin.clock = 100.2
	GameClock.from_save(0.0)
	for i in 100:
		GameClock.go(0.1)
		ok(GameClock.next().is_empty(), "paused: no step")
		GameClock.done()
	ok(is_equal_approx(Coin.clock, 100.2), "paused: the clock stands still (%.2f)" % Coin.clock)
	# as fast as it says
	Growth.speed = "fastest"
	Coin.clock = 10.0
	GameClock.from_save(0.0)
	for i in 60:
		GameClock.go(1.0 / 60.0)
		while not GameClock.next().is_empty():
			pass
		GameClock.done()
	ok(absf(Coin.clock - 20.0) < 0.01, "10x: ten seconds of the game in a real second (%.2f)" % (Coin.clock - 10.0))
	# a save in the middle of a step, or while the rules wait, goes on with the same steps
	Growth.speed = "slow"
	Coin.clock = 30.0
	GameClock.from_save(0.0)
	for i in 13:
		GameClock.go(0.1)
		GameClock.done()                                       # (the rules wait: 1.3 seconds are owed)
	var behind := GameClock.to_save()
	var at := Coin.clock
	ok(absf(behind - 1.3) < 0.001 and absf(at - 31.3) < 0.001, "the rules owe %.2f seconds at %.2f" % [behind, at])
	Coin.clock = 0.0
	GameClock.go(0.0)
	Coin.clock = at
	GameClock.from_save(behind)
	GameClock.go(0.0)
	var first := GameClock.next()
	ok(not first.is_empty() and is_equal_approx(Coin.clock, 30.0 + step), "after loading they go on where they were (%.2f)" % Coin.clock)
	# the clock set from outside (New game, a test): the rules go on from there
	Coin.clock = 50.1
	GameClock.go(step)
	ok(not GameClock.next().is_empty() and Coin.clock >= 50.1 and Coin.clock <= 50.1 + step, "and from where the clock is set (%.2f)" % Coin.clock)
	# a computer that cannot keep up
	GameClock.from_save(0.0)
	Growth.speed = "fastest"
	for i in 1000:
		GameClock.go(0.133)
	ok(GameClock.owed <= float(GameClock.cfg().at_most) + 0.001, "a computer too slow for 10x falls at most %.0f seconds behind (%.1f)" % [float(GameClock.cfg().at_most), GameClock.owed])
	Growth.speed = "slow"
	print("Game clock tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
