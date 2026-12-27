extends RefCounted
## H2, the last check: the net in the game as it runs, by what is really drawn. A save with fishing boats (three islands of the late save): each time some man
## comes to one of eight moments of his throw the game is paused (nothing may move, the net in the air neither) and goes on (no jump). Then a day on which the
## speed is raised in the middle of throws (no jump, no boat on its way with its net in the water, none faster than he can), the boats drawn again, a boat
## taken away and the switch pressed in the middle of a throw, a save and a load while the net is in the water, and a new town.
##   godot --headless --fixed-fps 12 --path godot -- --play --plotdraw --askplots --net --qasave=late --qa=res://tests/qa/net_check.gd
## It says PASS or FAIL. (Once dawn to dusk, about five minutes.)
const QA := preload("res://tests/qa/qa.gd")
const MOMENTS := {"getting up": [0.5, 3.0], "gathering": [1.0, 3.5], "throwing": [-0.7, -0.05], "the net in the air": [0.1, 0.0], "sinking": [0.1, 2.0], "hauling": [2.0, 6.0], "shaking": [0.0, 1.5], "laying it away": [0.5, 3.0]}

static var loaded := {}                 # what was drawn when the game was saved: the scene is made again by a load, and this script with it
var m
var f: PlotField
var fails := 0
var checks := 0
var was := {}                            # boat -> {"at", "yaw", "t"} a frame ago
var worst := {"step": 0.0, "turn": 0.0, "pace": 0.0, "wet": 0.0}
var limit := 3.2                         # metres a second a boat may be seen to move (he pulls 1.9 at most; it may make up 1.5)
var why := ""


func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		fails += 1
	print("Net check: %s: %s" % ["yes" if yes else "FAIL", what])


func _boats() -> Array:
	return f.boats_node.get_children().filter(func(b): return not b.is_queued_for_deletion() and b.has_meta("crew") and (b.get_meta("crew") as GozzoNew).net != null)


func _key(b: Node3D) -> String:
	return str(b.get_meta("place", b.name))


func _frame() -> void:
	await m.get_tree().process_frame
	_look()


## Every frame: how far each boat went since the last, and how far on its man is.
func _look() -> void:
	var dt: float = m.get_process_delta_time()
	var now := {}
	for b: Node3D in _boats():
		var g: GozzoNew = b.get_meta("crew")
		var e := {"at": Vector2(b.position.x, b.position.z), "yaw": b.rotation.y, "t": g.net.throw.t, "aboard": g.rowing.aboard, "wet": g.net.throw.wet(), "ramp": b.has_meta("ramp")}
		now[_key(b)] = e
		var o: Dictionary = was.get(_key(b), {})
		if o.is_empty() or dt <= 0.0:
			continue
		var step: float = (e.at as Vector2).distance_to(o.at) / dt
		var turn := rad_to_deg(absf(angle_difference(o.yaw, e.yaw))) / dt
		if (e.wet or o.wet) and step > worst.wet:
			worst.wet = step
		if step > worst.step and not e.ramp:
			worst.step = step
			if step > limit:
				print("Net check:   %s goes %.1f m/s (%s): from %s to %s, t %.1f to %.1f, aboard %s to %s, held %s, %.1f m off" % [_key(b), step, why, o.at, e.at, o.t, e.t, o.aboard, e.aboard, g.net._held, g.net._off.length()])
		if (e.t >= 0.0 or o.t >= 0.0) and turn > worst.turn:
			worst.turn = turn
		if e.t > o.t and o.t >= 0.0 and not (e.t > float(g.net.throw.times.sunk) and e.t < float(g.net.throw.times.haul) + 0.3) and not (absf(e.t - float(g.net.throw.times.lay)) < 0.3):
			worst.pace = maxf(worst.pace, (e.t - o.t) / dt)
		if e.t < 0.0 and o.wet:
			ok(false, "%s has no net out any more, from one frame to the next (%.1f s)" % [_key(b), o.t])
		if not e.aboard and e.t >= 0.0:
			ok(false, "%s: nobody aboard and yet he throws" % _key(b))
		var men := int(g.man.visible) + int(g.net.man.visible)
		if men != int(e.aboard):
			ok(false, "%s: %d men drawn, aboard %s" % [_key(b), men, e.aboard])
	was = now


## All that is drawn of the boats at sea (places to a tenth of a millimetre).
func _state() -> String:
	var out := []
	for b: Node3D in _boats():
		var g: GozzoNew = b.get_meta("crew")
		out.append([_key(b), snappedf(b.position.x, 0.0001), snappedf(b.position.z, 0.0001), snappedf(b.rotation.y, 0.0001), g.net.throw.t, g.net.throw.rate, g.rowing.out, g.rowing.phase, g.net._since, g.net._off, g.net._aimed, g.net.man.visible, g.net.drops.visible,
			g.net.net.get_instance_shader_parameter("rows"), g.net.net.get_instance_shader_parameter("part"), g.net.man.get_instance_shader_parameter("rows"), g.net.man.get_instance_shader_parameter("part")])
	return str(out) + str(NetShow._clock) + str(NetShow._rings)


func _at(g: GozzoNew) -> String:
	var T: Dictionary = g.net.throw.times
	var t := g.net.throw.t
	var from := {"getting up": 0.0, "gathering": float(T.up), "throwing": float(T.release), "the net in the air": float(T.release), "sinking": float(T.land), "hauling": float(T.haul), "shaking": float(T.shake), "laying it away": float(T.lay)}
	for k in MOMENTS:
		var z: float = float(T.land) - 0.1 if k == "the net in the air" else float(from[k]) + float(MOMENTS[k][1])
		if t > float(from[k]) + float(MOMENTS[k][0]) and t < z:
			return k
	return ""


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true
	Play.cfg["autosave"] = false
	if not loaded.is_empty():
		await _after_load()
		return
	ok(NetThrow.on(), "the net is on (--net)")
	Growth.speed = "slow"
	var day := float(Coin.cfg.rent.every_seconds)
	Coin.clock = day * 0.02
	print("Net check: the clock of a throw: ", NetShow.parts.times)
	# 1. a day at the normal speed: a pause at each moment of a throw
	var left := MOMENTS.keys()
	var n := 0
	why = "normal speed"
	while Coin.clock < day * 0.8 and n < 20000 and not left.is_empty():
		n += 1
		await _frame()
		for b in _boats():
			var k := _at(b.get_meta("crew"))
			if k == "" or not left.has(k):
				continue
			left.erase(k)
			await _pause(k)
			break
	ok(left.is_empty(), "paused at every moment of a throw (%s not seen)" % str(left))
	ok(worst.step < limit, "no boat jumps at the normal speed (%.2f m/s at most)" % worst.step)
	ok(worst.wet < 0.25, "a boat lies still with its net in the water (%.2f m/s)" % worst.wet)
	ok(worst.pace < float(NetThrow.cfg.throwing.fastest) + 0.03, "no man goes faster than %.2f times (%.2f)" % [NetThrow.cfg.throwing.fastest, worst.pace])
	# 2. the speed raised in the middle of a throw, to fast and to fastest
	for sp in ["fast", "fastest"]:
		if not Growth.cfg.speeds.has(sp):
			continue
		await _faster(sp, day)
	# 3. the boats drawn again, one taken away, the switch, in the middle of a throw
	await _drawn_again(day)
	# 4. a save and a load with a net in the water
	Growth.speed = "slow"
	if not await _until(day, func(g): return g.net.throw.t > float(g.net.throw.times.land) + 1.0 and g.net.throw.wet()):
		ok(false, "nobody threw before the save")
	f.save_game("netmid")
	loaded = {"fails": fails, "checks": checks, "clock": Coin.clock, "boats": {}}
	for b in _boats():
		loaded.boats[_key(b)] = {"at": Vector2(b.position.x, b.position.z), "t": b.get_meta("crew").net.throw.t, "aboard": b.get_meta("crew").rowing.aboard}
	f.load_game("netmid")                                     # the scene is made again; tests/play/flags.gd starts this script anew


func _pause(k: String) -> void:
	var sp := Growth.speed
	Growth.speed = "paused"
	await _frame()
	await _frame()
	var a := _state()
	for i in 30:
		await _frame()
	var z := _state()
	if a != z:
		for i in mini(a.length(), z.length()):
			if a[i] != z[i]:
				print("Net check:   was ...%s, is ...%s" % [a.substr(maxi(0, i - 120), 200), z.substr(maxi(0, i - 120), 200)])
				break
	ok(a == z, "paused while a man is %s: nothing moves" % k)
	var before := was.duplicate(true)
	Growth.speed = sp
	await _frame()
	await _frame()
	var far := 0.0
	var on := 0.0
	for q in was:
		if before.has(q) and not was[q].ramp:
			far = maxf(far, (was[q].at as Vector2).distance_to(before[q].at))
			if was[q].t >= 0.0 and before[q].t >= 0.0:
				on = maxf(on, was[q].t - before[q].t)
	ok(far < 0.7 and on < 0.4, "and goes on where it was (%.2f m, %.2f s in two frames)" % [far, on])


## Dawn again, and on until somebody is where `yes` says.
func _until(day: float, yes: Callable) -> bool:
	Coin.clock = day * 0.02
	for i in 5:
		await m.get_tree().process_frame
	was = {}
	for i in 20000:
		await _frame()
		if _boats().any(func(b): return yes.call(b.get_meta("crew"))):
			return true
		if Coin.clock > day * 0.8:
			break
	return false


func _faster(sp: String, day: float) -> void:
	Growth.speed = "slow"
	why = "made %s in the middle of a throw" % sp
	if not await _until(day, func(g): return g.net.throw.t > float(g.net.throw.times.release) + 0.3 and g.net.throw.wet()):
		ok(false, "nobody threw before the speed was raised")
		return
	var busy := _boats().filter(func(b): return b.get_meta("crew").net.throw.busy())
	var speeds := float(Growth.cfg.speeds.slow) / maxf(0.001, float(Growth.cfg.speeds[sp]))
	worst = {"step": 0.0, "turn": 0.0, "pace": 0.0, "wet": 0.0}
	limit = INF                                                # (a boat that rows goes as fast as its day runs; those with a net are looked at below)
	Growth.speed = sp
	var after := {}
	var most := 0.0
	var began := 0
	var seen := {}
	for b in busy:
		seen[_key(b)] = b.get_meta("crew").net.throw.t
	for i in 12 * 60:
		var o := was.duplicate(true)
		await _frame()
		for k in was:
			if o.has(k) and o[k].t < 0.0 and was[k].t >= 0.0:
				began += 1
			if seen.has(k) and o.has(k):
				var d: float = (was[k].at as Vector2).distance_to(o[k].at)
				if was[k].aboard:
					most = maxf(most, d)
				elif o[k].aboard:
					after[k] = d
	ok(worst.wet < 0.25, "%s in the middle of a throw: no boat leaves with its net in the water (%.2f m/s)" % [sp, worst.wet])
	ok(worst.pace < float(NetThrow.cfg.throwing.fastest) + 0.03, "and nobody hurries more than he can (%.2f)" % worst.pace)
	ok(not _boats().any(func(b): return b.get_meta("crew").net.throw.wet()), "and every net is in a minute later")
	ok(most < 2.5, "those boats go home without a jump (%.2f m in one frame at most, the day %.0f times as fast), and are home with a last step of %s m" % [most, speeds, str(after.values().map(func(x): return snappedf(x, 0.01)))])
	for k in after:
		ok(after[k] < 1.2, "%s comes to its mooring, not all at once (%.2f m)" % [k, after[k]])
	print("Net check:   at %s %d throws were begun after that" % [sp, began])
	limit = 3.2


func _drawn_again(day: float) -> void:
	Growth.speed = "slow"
	why = "drawn again"
	ok(await _until(day, func(g): return g.net.throw.t > float(g.net.throw.times.release) + 0.2 and g.net.throw.t < float(g.net.throw.times.land)), "a net is in the air")
	worst = {"step": 0.0, "turn": 0.0, "pace": 0.0, "wet": 0.0}
	var b: Node3D = _boats().filter(func(x): return x.get_meta("crew").net.throw.wet())[0]
	var k := _key(b)
	var t: float = b.get_meta("crew").net.throw.t
	f._boats_sig = ""
	f._draw_boats()
	await _frame()
	await _frame()
	var g: GozzoNew = _boats().filter(func(x): return _key(x) == k)[0].get_meta("crew")
	ok(g.net.throw.t >= t and g.net.throw.t < t + 0.4, "the boats drawn again: he goes on with his throw (%.2f, %.2f)" % [t, g.net.throw.t])
	ok(worst.step < limit, "and no boat jumps (%.2f m/s)" % worst.step)
	# taken away: its house is no fishing house any more
	var n := NetThrow.all.size()
	var hid := str(_boats().filter(func(x): return _key(x) == k)[0].get_meta("house"))
	var kept = f.trade.boats[hid]
	f.trade.boats.erase(hid)
	f._boats_sig = ""
	f._draw_boats()
	g = null
	for i in 60:
		await _frame()
	ok(_boats().filter(func(x): return _key(x) == k).is_empty(), "a boat taken away in the middle of its throw is gone")
	ok(NetThrow.all.filter(func(w): return w.get_ref() != null).size() == _boats().size(), "and its man with it (%d boats, %d men; %d before)" % [_boats().size(), NetThrow.all.filter(func(w): return w.get_ref() != null).size(), n])
	f.trade.boats[hid] = kept
	f._boats_sig = ""
	f._draw_boats()
	# the switch
	ok(await _until(day, func(x): return x.net.throw.t > float(x.net.throw.times.land) + 0.5 and x.net.throw.wet()), "a net is in the water")
	var at := {}
	for x in _boats():
		at[_key(x)] = Vector2(x.position.x, x.position.z)
	StoneRun.set_on("net", false)
	m._stone_switched("net")
	for i in 40:
		await m.get_tree().process_frame
	var all := f.boats_node.get_children().filter(func(x): return not x.is_queued_for_deletion() and x.has_meta("crew"))
	ok(all.all(func(x): return x.get_meta("crew").net == null and x.get_node_or_null("Net") == null), "switched off in the middle of a throw: no net in any boat")
	ok(all.all(func(x): return x.get_meta("crew").man.visible == x.get_meta("crew").rowing.aboard and not x.get_meta("crew").rowing.lay), "one man in each boat that is out, and none keeps his oars in")
	for x in all:
		var xg: GozzoNew = x.get_meta("crew")
		if xg.man.visible != xg.rowing.aboard or xg.rowing.lay:
			print("Net check:   %s: the man seen %s, aboard %s, his oars kept in %s, out %.2f" % [_key(x), xg.man.visible, xg.rowing.aboard, xg.rowing.lay, xg.rowing.out])
	ok(int((m.valley_sea.mat as ShaderMaterial).get_meta("rings", 0)) == 0, "and no ring is left standing on the water")
	var off := 0.0
	for x in all:
		if at.has(_key(x)) and x.get_meta("crew").rowing.aboard and not x.has_meta("ramp"):
			off = maxf(off, (at[_key(x)] as Vector2).distance_to(Vector2(x.position.x, x.position.z)))
	print("Net check:   a boat was moved %.1f m at most in the 3 s after the switch" % off)
	StoneRun.set_on("net", true)
	m._stone_switched("net")
	for i in 5:
		await m.get_tree().process_frame
	ok(_boats().size() == all.size(), "and on again: every boat has its net")


func _after_load() -> void:
	fails = loaded.fails
	checks = loaded.checks
	f = m.field
	Growth.speed = "paused"
	await _frame()
	ok(absf(Coin.clock - float(loaded.clock)) < 1.5, "loaded: the day goes on where it was (%.1f, saved at %.1f)" % [Coin.clock, loaded.clock])
	var off := 0.0
	var same := true
	for b in _boats():
		var o: Dictionary = loaded.boats.get(_key(b), {})
		same = same and not o.is_empty()
		if not o.is_empty() and not b.has_meta("ramp"):
			off = maxf(off, (o.at as Vector2).distance_to(Vector2(b.position.x, b.position.z)))
	ok(same and _boats().size() == (loaded.boats as Dictionary).size(), "with the same boats (%d)" % _boats().size())
	ok(off < 4.0, "each where it was (%.2f m at most)" % off)
	ok(not _boats().any(func(b): return b.get_meta("crew").net.throw.wet()), "no net is half in the water: whoever threw begins afresh")
	ok(NetShow._rings.is_empty(), "no ring of the game before it is on the water")
	Growth.speed = "slow"
	worst = {"step": 0.0, "turn": 0.0, "pace": 0.0, "wet": 0.0}
	why = "after the load"
	var threw := 0
	for i in 12 * 90:
		var o := was.duplicate(true)
		await _frame()
		for k in was:
			threw += int(o.has(k) and o[k].t < 0.0 and was[k].t >= 0.0)
	ok(worst.step < limit and worst.wet < 0.25, "no boat jumps in the minute and a half after it (%.2f m/s, %.2f with its net out), %d throws begun" % [worst.step, worst.wet, threw])
	# a new town
	was = {}
	f.new_game()
	for i in 60:
		await m.get_tree().process_frame
	ok(_boats().is_empty() and NetThrow.all.filter(func(w): return w.get_ref() != null).is_empty() and NetShow._rings.is_empty(), "a new town: no boat, no man, no ring of the old one (%d, %d)" % [_boats().size(), NetThrow.all.size()])
	print("Net check: %d looked at, %d wrong: %s" % [checks, fails, "PASS" if fails == 0 else "FAIL"])
	loaded = {}
	m.get_tree().quit(0 if fails == 0 else 1)
