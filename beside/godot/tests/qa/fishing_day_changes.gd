extends "res://tests/qa/fishing_day.gd"
## H1 (second half): something changes in the middle of the morning, with the boats out at sea, and the day goes on: are the boats still where they
## were, is anybody in two places, is every boat home when its fish lands? Read as in fishing_day.gd (its faults are counted the same way).
##   godot --headless --fixed-fps 5 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/fishing_day_changes.gd [--what=bin,use]
## bin: a fishing house taken away; use: a fishing house turned into a home; level: every fishing house a level higher; livefish, realcarry, newtime, gozzo: that switch
## off for 20 seconds and on again; new: a new game (nothing of the old town's boats may be left); at which second of the day: --at=95.

var _was := {}
var _jumps := []


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	Growth.speed = QA.arg("qaspeed", "slow")
	var at := float(QA.arg("at", "95"))
	for what in QA.arg("what", "none,use,level,livefish,realcarry,newtime,gozzo,bin").split(","):
		Coin.clock = float(Coin.cfg.rent.every_seconds) - 1.0      # from dawn, each time
		var today := Records.today
		faults = []
		_n_faults = 0
		_jumps = []
		_was = {}
		B = {}
		while Records.today == today:
			await m.get_tree().process_frame
		await _until(at)
		var n := _boats().size()
		var out := _out()
		print("Changes: %s: %d boats, %d of them at sea" % [what, n, out])
		await _do(what)
		_was_only_here()
		if what == "new":
			for i in 60:
				await m.get_tree().process_frame
			print("Changes: after a new game: %d boats, crews %s, %d town plans" % [_boats().size(), str(f.fishing_day()._crews), LiveFish.towns.size()])
			break
		await _until(at + 20.0)
		if what in ["livefish", "realcarry", "newtime", "gozzo"]:
			await _do(what)
			_was_only_here()
		await _until(250.0)
		print("Changes: %s: now %d boats, %d at sea at 250 s; %d faults, %d jumps" % [what, _boats().size(), _out(), _n_faults, _jumps.size()])
		for e in faults.slice(0, 5) + _jumps.slice(0, 5):
			print("Changes FAULT: ", e)
		for k in B:
			if B[k].times.has("home") and B[k].times.has("lands") and str(B[k].how).find("no crew") < 0:
				print("Changes:   %s home %.1f, fish lands %.1f" % [k, B[k].times.home, B[k].times.lands])
	m.get_tree().quit()


func _until(t: float) -> void:
	var day := float(Coin.cfg.rent.every_seconds)
	var last := Coin.clock
	while Coin.clock < t:
		await m.get_tree().process_frame
		_look(Coin.clock, day, absf(Coin.clock - last), true)
		_jump(Coin.clock - last)
		last = Coin.clock


func _out() -> int:
	return _boats().filter(func(b): return Vector2(b.position.x, b.position.z).distance_to(b.get_meta("home")) > 0.12).size()


## A boat that is further on than it can have rowed since the last look.
func _jump(dt: float) -> void:
	for b in _boats():
		var k := str(b.get_meta("place", b.name))
		var p := Vector2(b.position.x, b.position.z)
		if _was.has(k) and p.distance_to(_was[k]) > maxf(0.0, dt) * 3.0 + 0.5 and not b.has_meta("ramp"):
			_jumps.append("%s: %s goes %.1f m in %.2f s" % [_hm(Coin.clock), k, p.distance_to(_was[k]), dt])
		_was[k] = p


## What stands where right after the change, against the last look before it.
func _was_only_here() -> void:
	var gone := []
	for b in _boats():
		var k := str(b.get_meta("place", b.name))
		var p := Vector2(b.position.x, b.position.z)
		if _was.has(k) and p.distance_to(_was[k]) > 1.5:
			gone.append("%s %.1f m" % [k, p.distance_to(_was[k])])
	print("Changes:   moved by the change itself: ", ", ".join(gone) if not gone.is_empty() else "none")
	_was = {}


func _do(what: String) -> void:
	var hs := _fishers()
	match what:
		"use":
			f.picked = hs[0].m
			print("Changes:   a home of the house at %s: '%s'" % [hs[0].m, f.choose_function("home")])
			f.close_picker()
		"bin":
			for h in hs:
				if h.has("pid") and PlotDraw.zones.has(PlotDraw.zone_of(str(h.pid))):
					print("Changes:   the house at %s is taken away" % h.m)
					f.zd_bin_one(str(h.pid))
					break
		"level":
			for h in hs:
				f.households.house_levels[f.house_id(h)] = int(f.households.house_levels.get(f.house_id(h), 1)) + 1
			f.refresh(false)
		"livefish":
			LiveFish.off = not LiveFish.off
		"realcarry":
			RealCarry.on = not RealCarry.on
		"newtime":
			NewTime.on = not NewTime.on
		"gozzo":
			StoneRun.set_on("gozzo", not GozzoNew.on())
			m._stone_switched("gozzo")
		"new":
			f.new_game()
	for i in 2:
		await m.get_tree().process_frame
