extends "res://tests/qa/doors.gd"
## X1X2 (25 Dec 2026): where the time goes in the ways up to doors: --streets=N layouts or --qasave=<slot>. Without a window.
var by := {}


func run(main) -> void:
	m = main
	f = m.field
	Growth.speed = "slow"
	Play.ready()
	Play.cfg["autosave"] = false
	for i in 10:
		await m.get_tree().process_frame
	if QA.arg("street") != "":
		var n := int(QA.arg("street"))
		f.new_game()
		f.finish_steps()
		_stand_all(_layout(KINDS[n % KINDS.size()], RandomNumberGenerator.new(), n))
	f.finish_steps()
	var V: DoorStepsView = f.door_steps
	for r in 30:
		for on: bool in [false, true]:
			StoneRun.set_on("stairs", on)
			StoneRun.set_on("lowstep", on)
			_t("all, new" if on else "all, old", func(): f._draw_steps())
			if on:
				_t("all, new, nothing changed", func(): f._draw_steps())
		if V.has_method("forget"):
			V.call("forget")
			_t("all, new, everything changed", func(): f._draw_steps())
		var d := []
		_t("the doors", func(): d.append_array(V.doors()))
		var up := d.filter(func(D): return float(D.drop) >= 0.05)
		_t("what stands near", func(): V.things(up))
		_t("the plan", func(): V.plan())
		await m.get_tree().process_frame
	f.movers.on = true
	for r in 7:                                                 # the day's ways of people, mules and carts: led round the steps and up them
		for on: bool in [false, true]:
			StoneRun.set_on("stairs", on)
			StoneRun.set_on("lowstep", on)
			f._draw_steps()
			f.movers.dirty = true
			await f.movers._build()
			var what := "the day's ways, " + ("new" if on else "old")
			if not by.has(what):
				by[what] = []
			by[what].append(float(f.movers.build_ms))
	for k in by:
		by[k].sort()
		print("time: %-32s %.2f ms (%.2f to %.2f)" % [k, by[k][by[k].size() / 2], by[k][0], by[k][-1]])
	m.get_tree().quit()


func _t(what: String, act: Callable) -> void:
	var t := Time.get_ticks_usec()
	act.call()
	if not by.has(what):
		by[what] = []
	by[what].append((Time.get_ticks_usec() - t) / 1000.0)
