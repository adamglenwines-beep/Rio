extends "res://tests/qa/own_stairs.gd"
## N5c: how long does the picture stand still when the player places stairs or a ramp, takes them away or takes them back? With real clicks, at a piazza, a quay, a road and a
## terrace of a saved town, each thing --rounds= times (3). Runs on every version since v1.486; lines begin with "Stop". One command, one table:
##   godot --headless --path godot -- --play --plotdraw --askplots --qa=res://tests/qa/stairs_stop.gd --qasave=late [--rounds=3] [--only=first,pad,quay,lane,terrace,ramp] [--each] [--words]
##   ST1 (v1.514): stairs and ramps take a minute now: here they stand at once, as before, unless --works: then the click only begins them, and "the last stone" is a line of its own.
##   --middle: not a timing: after each click the next thing (another click, Ctrl+Z, a save, a new day, all planned anew) comes 1 to 30 pictures later, while the town is still following.
##     (With --fixed-fps 30 before the --, so that every run begins at the same second.) Prints "MID ..." lines of what the town is then; with --wholeclick the click works all out at once, as before N5c: the two must print the same.
## "stands still" = the longest single picture after the click; "over 50" = all pictures longer than 50 ms together; "seen" = until the stairs are in the picture (or out of it);
## "done" = until the ways, the day's plan and all drawing follow. Pictures are counted in the game's own computing time (other programs on the machine do not count), seen and
## done on the clock, at 60 pictures a second. --each: every picture over 30 ms. --words: the hour stands and after each thing one line "WORDS" says what the town is then: two
## versions with the same words have done the same.

const Works := "res://scripts/step_works.gd"                # (not there before v1.514)
const Words := preload("res://tests/qa/picture_words.gd")
const KINDS := {"pad": "a piazza", "quay": "a quay", "lane": "a road", "terrace": "a terrace"}

var rec := []                          # since start(): [computing ms, clock ms, the pieces]
var rec_on := false
var cpu0 := 0
var clock0 := 0
var began := 0
var seen_at := -1.0
var look0 := 0
var rows2 := {}                        # what -> [[longest, over 50, seen, done, pieces of all, pieces of the longest], ...]
var order := []
var at_word := 0


func tick() -> void:
	if not rec_on:
		return
	var c := FreezeLog.now()
	var t := Time.get_ticks_usec()
	rec.append([minf(c - cpu0, t - clock0) / 1000.0, (t - clock0) / 1000.0, FreezeLog.fine_parts])   # (the machine sometimes books computing late, on a picture that cannot have held it)
	FreezeLog.fine_parts = {}
	if seen_at < 0.0 and drawn() != look0:
		seen_at = (t - began) / 1000.0
	cpu0 = FreezeLog.now()
	clock0 = Time.get_ticks_usec()


## The stairs and ramps as they hang in the picture, as one number.
func drawn() -> int:
	var all := []
	for c in f.get_children():
		if str(c.name).begins_with("OwnStairs") and not c.is_queued_for_deletion():
			all.append(c.get_instance_id())
	for c in f.services_node.get_children():
		if not c.is_queued_for_deletion() and c is Node3D and c.visible:
			all.append(c.get_instance_id())
	return hash(all)


func settled() -> bool:
	if not f._steps.is_empty() or f._live_sig != f._live_key() or not f._plans_left.is_empty():
		return false
	if f.has_method("town_behind") and f.town_behind():        # (N5c: the town is still being worked out)
		return false
	return f.movers == null or not (f.movers.dirty or f.movers._building)


## Everything from now on belongs to `act` (a click), until the town has followed.
func watch(what: String, act: Callable) -> void:
	for i in 900:
		await m.get_tree().process_frame
		if settled() and i > 8:
			break
	await frames(4)
	FreezeLog.fine_parts = {}
	rec = []
	look0 = drawn()
	seen_at = -1.0
	began = Time.get_ticks_usec()
	clock0 = began
	cpu0 = FreezeLog.now()
	rec_on = true
	await act.call()
	var quiet := 0
	var done := 0.0
	var town := 0.0                                            # when all that is drawn stands as it will stay (the rest: the day's plan and who walks where)
	for i in 900:
		await m.get_tree().process_frame
		quiet = quiet + 1 if settled() else 0
		if not f._steps.is_empty():
			town = (Time.get_ticks_usec() - began) / 1000.0
		if quiet == 0:
			done = (Time.get_ticks_usec() - began) / 1000.0
		if quiet >= 12:
			break
	rec_on = false
	if quiet < 12:
		print("Stop: %s: NOT DONE after 900 pictures (%s)" % [what, str([f._steps.size(), f._live_sig == f._live_key(), f._plans_left.size(), f.movers.dirty, f.movers._building])])
	var most := 0
	var over50 := 0.0
	var all := {}
	for i in rec.size():
		if rec[i][0] > rec[most][0]:
			most = i
		if rec[i][0] > 50.0:
			over50 += rec[i][0]
		for k in rec[i][2]:
			all[k] = int(all.get(k, 0)) + int(rec[i][2][k])
		if QA.has("each") and rec[i][0] > 30.0:
			print("   %s, picture %d: %.0f ms: %s" % [what, i, rec[i][0], made_of(rec[i][2])])
	if not rows2.has(what):
		rows2[what] = []
		order.append(what)
	rows2[what].append([rec[most][0], over50, seen_at, done, all, rec[most][2], town])
	print("Stop: %-34s stands still %4.0f ms, over 50: %4.0f, seen %4.0f, town %5.0f, done %5.0f | %s" % [what, rec[most][0], over50, seen_at, town, done, made_of(rec[most][2])])
	if QA.has("words"):
		words(what)


func made_of(parts: Dictionary) -> String:
	var ks: Array = parts.keys().filter(func(k): return int(parts[k]) >= 2000)
	ks.sort_custom(func(a, b): return int(parts[a]) > int(parts[b]))
	return ", ".join(ks.slice(0, 14).map(func(k): return "%s %.0f" % [str(k).strip_edges(), int(parts[k]) / 1000.0]))


## The town as it stands now: what is drawn, who lives where, the day's plan, the ways it asks for, who walks where, what lies in the stores.
func words(what: String) -> void:
	var o: Dictionary = Words.words(f)
	var plans := []
	var ways := []
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		plans.append([tid, T.get("plan")])
		var lp: Array = f.ways_missing(func() -> void: ways.append(hash(var_to_str(f.live_plan(tid)))))
		ways.append(lp.size())
	o["plan"] = hash(var_to_str(plans))
	o["plan made anew"] = str(ways)
	o["trips"] = hash(var_to_str(f.movers.trips.map(func(t): return [t.get("path"), t.get("good"), t.get("kind"), t.get("why"), t.get("n")])) if f.movers else "")
	o["walks"] = int(f.walk_facts().walk_key)
	o["books"] = hash(var_to_str([Towns.books, Ramps.made, f.stairs().Own.made]))
	var parts := []
	for k in o:
		parts.append("%s %s" % [k, str(o[k])])
	print("WORDS %d %s: %s" % [at_word, what, ", ".join(parts)])
	at_word += 1


func press_at(sp: Vector2) -> void:                           # a click like the player's: down, up (the pointer is there already)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = m.get_viewport().get_final_transform() * sp
		ev.global_position = ev.position
		ev.pressed = down
		Input.parse_input_event(ev)
		await m.get_tree().process_frame
		if not down:
			Yes.yes(f)
		await m.get_tree().process_frame


func tool_of(stairs: bool, ramp: bool) -> void:
	f.set_tool("logistics")
	f.ramps().on = ramp
	f.stairs().on = stairs
	await frames(3)


func on_screen(mid: Vector2, y: float) -> Vector2:
	return m.get_viewport().get_camera_3d().unproject_position(Vector3(mid.x, y, mid.y))


## ST1: the last stone of all that is being built lies now.
func last_stone(what: String) -> void:
	if not QA.has("works") or load(Works).list.is_empty():
		return
	await watch("  the last stone, " + what, func():
		for w in load(Works).list:
			w.t0 = HarbourSite.now() - load(Works).secs()
		await frames(2))


func run(m_) -> void:
	m = m_
	f = m.field
	if ResourceLoader.exists(Works) and not QA.has("works"):
		load(Works).at_once()
	if QA.has("middle"):
		Growth.speed = "paused"
	P = m.play("play_test")
	await frames(12)
	m.get_viewport().disable_3d = true
	Engine.max_fps = 60
	PlotField.spread = true
	MoversView.on = true
	Play.ready()
	Play.cfg["autosave"] = false
	Growth.speed = "slow" if not QA.has("middle") else "paused"
	f.finish_steps()
	await frames(6)
	for t in Towns.books:
		Towns.book(int(t)).stock["stone"] = 60
	var only := QA.arg("only", "first,pad,quay,lane,terrace,ramp").split(",")
	if "first" in only:                                        # the very first click after the game was opened, before anything else was built
		await tool_of(true, false)
		var A0 := places("pad", 1)
		FreezeLog.fine_on = true
		m.get_tree().process_frame.connect(tick)
		Growth.speed = "paused" if QA.has("words") else "slow"
		if not A0.is_empty():
			var a0: Vector2 = (A0[0][0] as Vector2) + (A0[0][1] as Vector2) * 0.2
			await P._in_look(a0, 30.0)
			await P._in_move(P._in_at(a0))
			await frames(6)
			await watch("the first click after a load", func(): await press_at(P._in_at(a0)))
			await last_stone("the first")
			await watch("  back by Ctrl+Z, the first", func(): await P.game.play("drawn_plots")._pd_keyc(KEY_Z, true))
		m.get_tree().process_frame.disconnect(tick)
	if f.quays().standing().is_empty():
		for pts in [[Vector2(103, 4), Vector2(107, 14), Vector2(106, 25), Vector2(101, 35)], [Vector2(103, -38), Vector2(110.5, -37), Vector2(110.5, -23), Vector2(104, -22)]]:
			if f.quays().build(f.quays().look(pts)) == "":
				for q in f.services:
					if q.kind == "quay":
						q.erase("site")
						q.erase("laying")
				f.quays_changed()
				f.refresh(false)
				f.finish_steps()
	f.stairs().patience_ms = 1000.0
	await tool_of(true, false)
	var A := {}
	if QA.has("middle"):
		if QA.has("only"):
			for k in KINDS.keys() + ["ramp"]:
				if not k in only:
					not_now.append(k)
		await middle()
		m.get_tree().quit()
		return
	for kind in KINDS:
		if kind in only or kind == "pad":
			A[kind] = places(kind)
			if A[kind].is_empty():
				print("Stop: no place at %s" % KINDS[kind])
	f.stairs().patience_ms = float(f.stairs().Own.cfg.patience)
	FreezeLog.fine_on = true
	m.get_tree().process_frame.connect(tick)
	Growth.speed = "paused" if QA.has("words") else "slow"
	await watch("nothing", func(): await frames(20))
	for r in int(QA.arg("rounds", "3")):
		for kind in KINDS:
			if kind in only and not A[kind].is_empty():
				await stairs_at(kind, A[kind][0])
		if "ramp" in only:
			await ramp_once(r)
	table()
	m.get_tree().quit()


func stairs_at(kind: String, e: Array) -> void:
	var L: Dictionary = e[2]
	var at: Vector2 = L.land.at if L.has("land") else e[0]
	var out: Vector2 = L.land.out if L.has("land") else e[1]
	var spot := at + out * 0.2
	var made: Array = f.stairs().Own.made
	await tool_of(true, false)
	await P._in_look(spot, 30.0)
	await P._in_move(P._in_at(spot))
	await frames(6)
	await watch("stairs at %s" % KINDS[kind], func(): await press_at(P._in_at(spot)))
	await last_stone(KINDS[kind])
	if made.is_empty():
		print("Stop: NOTHING BUILT at %s (%s)" % [KINDS[kind], str(f.note)])
		return
	await watch("  back by Ctrl+Z, %s" % KINDS[kind], func(): await P.game.play("drawn_plots")._pd_keyc(KEY_Z, true))
	if not made.is_empty():
		print("Stop: Ctrl+Z took nothing back at %s" % KINDS[kind])
	await watch("stairs at %s" % KINDS[kind], func(): await press_at(P._in_at(spot)))
	await last_stone(KINDS[kind])
	f.set_tool("delete")
	await frames(3)
	var F: Dictionary = f.stairs().standing()[0]
	var mid: Vector2 = (F.top as Vector2) + (F.way as Vector2) * float(F.long) * 0.5
	var sp := on_screen(mid, (float(F.y) + float(F.low)) * 0.5)
	await P._in_move(sp)
	await frames(6)
	await watch("  deleted, %s" % KINDS[kind], func(): await press_at(sp))
	if not made.is_empty():
		print("Stop: Delete took nothing away at %s (%s; hover %s, flight %s, tool %s)" % [KINDS[kind], str(f.note), str(f._hover), str(F), str(f.tool)])
		f.stairs().remove(made[0], true)
	await tool_of(true, false)


var ramp_at := {}
func find_ramp() -> void:
	for F in f.ramps().flights():
		if F.of == "pad" and not F.has("ramp"):
			var o: Dictionary = f.ramps().offer(F)
			if not o.has("why") and o.has("ground"):
				ramp_at = {"at": F.at, "w": F.w}
				return


func look_at_steps(w: Dictionary) -> Vector2:
	var S: Array = f.ramps()._steps_shape(w)
	var mid := Vector2.ZERO
	for q in S[0]:
		mid += q / S[0].size()
	await P._in_look(mid, 34.0)
	return on_screen(mid, (S[1] + S[2]) * 0.5)


## The first steps of a piazza (or a quay) that can be a ramp to open ground: made into one, and into steps again.
func ramp_once(r: int) -> void:
	await tool_of(false, true)
	if ramp_at.is_empty():
		find_ramp()
	if ramp_at.is_empty():
		print("Stop: no steps at a piazza can be a ramp here")
		return
	var sp: Vector2 = await look_at_steps(ramp_at.w)
	var mid := Vector2.ZERO
	await P._in_move(sp)
	await frames(6)
	var n := Ramps.made.size()
	await watch("a ramp from a piazza", func(): await press_at(sp))
	await last_stone("a ramp")
	if Ramps.made.size() <= n:
		print("Stop: NO RAMP (%s)" % str(f.note))
		return
	var R := {}
	for q in f.ramps().on_ground():
		if (q.was.head as Vector2).distance_to(ramp_at.at) < 1.0:
			R = q
	if not R.is_empty():
		mid = Vector2.ZERO
		var sh := Ramps.shape(R)
		for q in sh:
			mid += q / sh.size()
		sp = on_screen(mid, (float(R.low) + float(R.y)) * 0.5)
	await P._in_move(sp)
	await frames(6)
	await watch("  steps again (a click)", func(): await press_at(sp))
	if Ramps.made.size() > n:
		print("Stop: STILL A RAMP (%s)" % str(f.note))
		for x in Ramps.made.duplicate():
			Ramps.drop(x)
		f.refresh(false)
		f.finish_steps()


func table() -> void:
	var some := func(a: Array) -> String:
		a.sort()
		return "%4.0f to %4.0f" % [a[0], a[-1]] if a.size() > 1 else "%12.0f" % a[0]
	print("Stop table (ms; %d houses, %d lanes)        the longest picture | over 50 together |         seen |   town drawn |         done" % [f.plots.houses.size(), f.plots.lines.size()])
	for what in order:
		var R: Array = rows2[what]
		print("Stop table %-34s %12s |     %12s | %12s | %12s | %12s   (%d times)" % [what, some.call(R.map(func(x): return x[0])), some.call(R.map(func(x): return x[1])), some.call(R.map(func(x): return x[2])), some.call(R.map(func(x): return x[6])),
			some.call(R.map(func(x): return x[3])), R.size()])
	for what in order:
		var sum := {}
		for x in rows2[what]:
			for k in x[4]:
				sum[k] = int(sum.get(k, 0)) + int(x[4][k]) / rows2[what].size()
		print("Stop parts %-34s %s" % [what, made_of(sum)])


## The next thing comes while the town still follows the last one: is it the same town in the end?
var not_now := []
func middle() -> void:
	const NEXT := ["another click", "Ctrl+Z", "a save", "a new day", "all planned anew"]
	const WAITS := [1, 3, 6, 12, 30]
	Growth.speed = "paused"
	var of := []
	for kind in KINDS:
		of.append([kind, places(kind, 2)])
	of.append(["ramp", []])
	var n := 0
	for ki in of.size():
		var kind: String = of[ki][0]
		if kind in not_now:
			continue
		for ai in NEXT.size():
			for t in Towns.books:
				Towns.book(int(t)).stock["stone"] = 60
			var spot := func(i: int) -> Vector2:
				var L: Dictionary = of[ki][1][i % (of[ki][1] as Array).size()][2]
				return (L.land.at if L.has("land") else L.top) + (L.land.out if L.has("land") else L.way) * 0.2
			var sp := Vector2.ZERO
			if kind == "ramp":
				await tool_of(false, true)
				if ramp_at.is_empty():
					find_ramp()
				sp = await look_at_steps(ramp_at.w)
			else:
				if (of[ki][1] as Array).is_empty():
					print("MID no place at ", kind)
					continue
				await tool_of(true, false)
				await P._in_look(spot.call(0), 30.0)
				sp = P._in_at(spot.call(0))
			await P._in_move(sp)
			await calm()
			var had := [Ramps.made.size(), f.stairs().Own.made.size()]
			await press_at(sp)
			var built: bool = had != [Ramps.made.size(), f.stairs().Own.made.size()]
			var w: int = WAITS[(ki + ai) % WAITS.size()]
			var behind := false
			if QA.has("wholeclick"):
				await calm()
			else:
				await frames(w)
				behind = f.town_behind() or not f._steps.is_empty()
			var said := ""
			match NEXT[ai]:
				"another click":
					if kind != "ramp":
						var s2: Vector2 = P._in_at(spot.call(1))
						await P._in_move(s2)
						await press_at(s2)
					else:
						await press_at(sp)
					said = str([Ramps.made.size(), f.stairs().Own.made.map(func(x): return x.at), f.note])
				"Ctrl+Z":
					await P.game.play("drawn_plots")._pd_keyc(KEY_Z, true)
					said = str([Ramps.made.size(), f.stairs().Own.made.size()])
				"a save":
					said = saved()
				"a new day":
					Growth.speed = "slow"
					f._play_tick(float(Coin.cfg.rent.every_seconds))
					Growth.speed = "paused"
				"all planned anew":
					f.refresh(true)
			await calm()
			await frames(30)
			await calm()
			print("MIDWAIT %s, %s: built %s, %d pictures later, still following: %s" % [kind, NEXT[ai], built, w, behind])
			print("MID %s, %s: %s | %s" % [kind, NEXT[ai], said, saved()])
			words("MID %s, %s" % [kind, NEXT[ai]])
			n += 1
			for x in f.stairs().Own.made.duplicate():
				f.stairs().Own.drop(x)
			for x in Ramps.made.duplicate():
				Ramps.drop(x)
			f.refresh(false)
			f.finish_steps()
			await calm()
	print("MID cases: ", n)


func calm() -> void:
	for i in 900:
		await m.get_tree().process_frame
		if GameClock.paused() and f._steps.is_empty() and not f.town_behind() and (f._live_sig != f._live_key() or not f._plans_left.is_empty()):   # (the clock stands, so the day's plan would wait for it to go on)
			f._live_tick(false)
			f._plans_left.clear()
		if settled() and i > 8:
			return
	print("Stop: NOT CALM: steps %d, live %s, plans left %d, behind %s, walkers dirty %s building %s waits %d; clock paused %s, days parts %d" % [f._steps.size(), f._live_sig == f._live_key(), f._plans_left.size(),
		f.town_behind() if f.has_method("town_behind") else false, f.movers.dirty, f.movers._building, f.movers._waits, GameClock.paused(), f._day_parts.size()])


## What a save would hold, one number for each part (not the clock on the wall).
func saved() -> String:
	var d: Dictionary = SaveGame.collect(f)
	var parts := []
	for k in d:
		if not k in ["_head", "when", "coin_clock"]:
			parts.append("%s %d" % [k, hash(var_to_str(d[k])) % 1000000])
	return ", ".join(parts)
