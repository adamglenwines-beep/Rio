extends RefCounted
## DAYEND1 (28 Dec 2026): the end of a day, which is worked out a little in each picture. A saved town, played day after day without a jump of the clock.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=town270 --qa=res://tests/qa/day_end.gd [--what=times] [--days=5] [--at=slow] [--secs=25] [--least=3] [--hours=2]
## times: how long is the longest picture while the day ends, and in the hours round it (the game's own computing time, without drawing)? 10x until shortly before, then --at.
## same: one word a day over all that a saved game holds, right after each day's end. The same for old and new, for --onego (all in one picture), and with --do= in the middle of the work:
##   save (a save by hand, read back and compared), click (a key), speed (10x and back), new (New game, and two days of it; --plain: at a quiet moment). Start it with --fixed-fps 60. --noon: not at the day's end but at midday, when every town is told to plan anew. --into=folder: what the words are made of is kept there.
const QA := preload("res://tests/qa/qa.gd")
var m
var f
var tree: SceneTree


static func cpu() -> float:
	var file := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return float(file.get_line().get_slice(" ", 0)) / 1000000.0 if file != null else Time.get_ticks_usec() / 1000.0


func made_of(parts: Dictionary) -> String:
	var least := 1000 * int(QA.arg("least", "3"))
	var ks: Array = parts.keys().filter(func(k): return int(parts[k]) >= least)
	ks.sort_custom(func(a, b): return int(parts[a]) > int(parts[b]))
	return ", ".join(ks.slice(0, 10).map(func(k): return "%s %.0f" % [str(k).strip_edges(), int(parts[k]) / 1000.0]))


func families() -> int:
	return Play.homes.values().reduce(func(a, b): return a + int(b), 0)


func run(m_) -> void:
	m = m_
	f = m.field
	tree = m.get_tree()
	m.get_viewport().disable_3d = true
	PlotField.spread = not QA.has("onego")
	MoversView.on = true
	Play.ready()
	Play.cfg["autosave"] = false
	Engine.max_fps = 60
	if QA.arg("what", "times") == "times":
		await times()
	else:
		await same()
	tree.quit()


func times() -> void:
	FreezeLog.ready()
	FreezeLog.on = true
	FreezeLog.fine_on = true
	Growth.speed = "slow"
	for i in 400:
		await tree.process_frame
	print("DayEnd: %d houses, %d families, day %d" % [f.plots.houses.size(), families(), int(Records.today)])
	var rounds := GameClock.day()
	for d in int(QA.arg("days", "5")):
		Growth.speed = "fastest"
		while Coin.clock < rounds - 20.0:
			await tree.process_frame
		Growth.speed = QA.arg("at", "slow")
		var ends := []
		var hours := []
		var over := false
		var began := 0
		var stood := 0
		FreezeLog.fine_parts = {}
		var c := cpu()
		while not over or Coin.clock < float(QA.arg("secs", "25")) or Coin.clock > rounds - 30.0:
			var ending: bool = not f._day_parts.is_empty()
			await tree.process_frame
			var ms := cpu() - c
			if not ending and not f._day_parts.is_empty():
				ending = true
				began = Time.get_ticks_msec()
			if ending and f._day_parts.is_empty():
				over = true
				stood = Time.get_ticks_msec() - began
			(ends if ending else hours).append([ms, "(second %.1f) " % Coin.clock + made_of(FreezeLog.fine_parts)])
			FreezeLog.fine_parts = {}
			c = cpu()
		var line := "DayEnd: day %d" % (d + 1)
		var told := []
		for g in [["the end", ends, 3], ["the hours round it", hours, int(QA.arg("hours", "2"))]]:
			var by: Array = g[1]
			by.sort_custom(func(a, b): return a[0] > b[0])
			line += " | %s: longest %.0f, next %.0f %.0f %.0f, over 100 ms: %d of %d, middle %.0f" % [g[0], by[0][0], by[1][0], by[2][0], by[3][0], by.filter(func(p): return p[0] > 100.0).size(), by.size(), by[by.size() / 2][0]]
			for k in int(g[2]):
				told.append("DayEnd:       %s, %.0f ms: %s" % [g[0], by[k][0], by[k][1]])
		print(line, " | the clock stood %d ms" % stood)
		for t in told:
			print(t)
	print("DayEnd: ends on day %d with %d families" % [Records.today, families()])


## All a saved game holds, without the hour it was saved at.
func state() -> String:
	var d: Dictionary = SaveGame.collect(f, true)
	for k in ["when", "_head", "version", "coin_clock", "clock_owed", "growth", "ways"]:
		d.erase(k)
	for t in d.live_fish:
		if d.live_fish[t] is Dictionary:
			d.live_fish[t].erase("boats_seen")                 # (a number that says whether the boats' lists were looked at: another in every run)
	return var_to_str(SaveGame._clean(d))


func same() -> void:
	var what := QA.arg("do")
	for i in 60:
		await tree.process_frame
	GameClock.owed = 0.0
	if QA.has("plain"):                                        # (New game at a quiet moment, to hold the one in the middle against)
		await _do("new", 0)
		return
	var all := []
	var done := 0
	for d in int(QA.arg("days", "5")):
		Growth.speed = "fastest"
		var day := int(Records.today)
		var noon := QA.has("noon")
		while f._day_parts.is_empty() and int(Records.today) == day:
			await tree.process_frame
			if noon and Coin.clock >= GameClock.day() * 0.5:
				noon = false
				f._live_sig = ""                                      # (as when a way has opened: every town wants another plan)
				var waited := 0
				while f.get("_dawn_out") is Dictionary and (f._dawn_out as Dictionary).is_empty() and waited < 600:
					waited += 1
					await tree.process_frame
				var half: bool = f.get("_dawn_out") is Dictionary and not (f._dawn_out as Dictionary).is_empty()
				if what != "" and half:
					done += 1
					if await _do(what, d):
						return
					Growth.speed = "fastest"
		Growth.speed = "paused"                                  # (the day's end goes on; the hours after it do not begin, so every run is looked at in the same moment)
		GameClock.owed = 0.0
		var pics := 0
		while not f._day_parts.is_empty():
			if what != "" and not QA.has("noon") and f.get("_dawn_out") is Dictionary and not (f._dawn_out as Dictionary).is_empty() and done <= d and pics >= d % 4:
				done += 1
				if await _do(what, d):
					return
			pics += 1
			await tree.process_frame
		for i in 400:
			await tree.process_frame
			if f._steps.is_empty() and not f.town_behind():
				break
		var s := state()
		all.append(s.md5_text())
		print("DayEnd: day %d, %d pictures, %s in the middle %d times: %s" % [d + 1, pics, what if what != "" else "nothing", done, all[-1]])
		if QA.arg("into") != "":
			var file := FileAccess.open("%s_%d.txt" % [QA.arg("into"), d + 1], FileAccess.WRITE)
			file.store_string(s)
	print("DayEnd: WORD %s, %d families" % ["".join(all).md5_text(), families()])


## Something the player does while the plan of the day is half made. True: the check ends here.
func _do(what: String, d: int) -> bool:
	match what:
		"save":
			var ok := SaveGame.save(f, "dayend_mid")
			var d1: Dictionary = str_to_var(FileAccess.get_file_as_string(SaveGame.path("dayend_mid")))
			var now: Dictionary = str_to_var(var_to_str(SaveGame.collect(f)))
			var other: Array = now.keys().filter(func(k): return not k in ["when", "_head", "ways"] and var_to_str(now[k]) != var_to_str(d1.get(k)))
			print("DayEnd: saved in the middle: %s, day's end over: %s, file and town differ in: %s" % [ok, f._day_parts.is_empty(), other])
		"click":
			var e := InputEventKey.new()
			e.keycode = KEY_SHIFT
			e.pressed = true
			Input.parse_input_event(e)
			Input.flush_buffered_events()
			await tree.process_frame
			var e2: InputEventKey = e.duplicate()
			e2.pressed = false
			Input.parse_input_event(e2)
			Input.flush_buffered_events()
			print("DayEnd: a key in the middle: day's end over: %s" % f._day_parts.is_empty())
		"speed":
			for sp in ["fastest", "slow", "paused"]:
				Growth.speed = sp
				if sp != "paused":
					GameClock.owed = 0.0
			print("DayEnd: 10x and back in the middle")
		"new":
			f.new_game()
			for i in 200:
				await tree.process_frame
			Growth.speed = "fastest"
			var day := int(Records.today)
			var pics := 0
			while int(Records.today) < day + 2 and pics < 6000:
				pics += 1
				await tree.process_frame
			print("DayEnd: New game in the middle: %d days on after %d pictures, towns %d, half a plan left: %s, asked ways held %d" % [int(Records.today) - day, pics, Towns.ids().size(), not f._dawn_out.is_empty(), f._walk_held])
			return true
	return false
