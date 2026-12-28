extends RefCounted
## H1 (second half): a whole day of a saved town as it is played, dawn to dawn, read from what is really drawn: when each fishing boat
## leaves, how fast it goes, how long it fishes, when it is home, when the rules land its fish, and when its man and child are seen ashore.
## The game's own loop runs (no window needed); --fixed-fps gives each frame the same slice of the day, as fast as the machine can:
##   godot --headless --fixed-fps 5 --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/fishing_day.gd
## --qaspeed=fast (or fastest): the same at a faster game speed (then --fixed-fps 60). --faults=40: how many faults are written out.
## --oldgozzo: the times and the catch as before H1, to compare the last line ("the day's fish").
## --qanight: two of the fishing houses fish anchovies by night (their boats have lamps), with a stall for them. --qaramp: a boat ramp for one house.
## A fault: a man or child of a boat drawn ashore while they are drawn aboard or their boat is away from its place; a boat away from
## its place with nobody in it (but for the ramp and the beach); somebody aboard a boat that lies at its place.
const QA := preload("res://tests/qa/qa.gd")
var m
var f: PlotField
var faults := []
var B := {}                            # boat key -> what was seen of it


func run(m_) -> void:
	m = m_
	f = m.field
	for i in 10:
		await m.get_tree().process_frame
	m.get_viewport().disable_3d = true                          # (in a window: what the graphics card is given is read back, the picture itself is not needed)
	SailingBoat.all = true                                      # (T3-net: a tartana's people are looked at wherever it is)
	Growth.speed = QA.arg("qaspeed", "slow")
	if QA.has("qamid"):                                         # a save made at so many seconds after dawn by --qasaveat, loaded: where the boats are now
		_where("after loading")
		m.get_tree().quit()
		return
	if QA.has("qanight"):
		await _anchovies()
	if QA.has("qaramp"):
		await _ramp()
	var day := float(Coin.cfg.rent.every_seconds)
	Coin.clock = day * 0.86                                     # before the anchovy boats leave, so that the day looked at begins with a whole night
	var last := Coin.clock
	var start := -1
	var frames := 0
	var ashore_most := 0
	var was_day := Records.today
	var T0 := {}
	var pause_at := {}
	while frames < 60000:
		await m.get_tree().process_frame
		frames += 1
		if Records.today != was_day:
			if start >= 0:
				break
			was_day = Records.today
			start = Records.today
			T0 = _sum()
			print("Fishing day: day %d begins, %d boats" % [Records.today, _boats().size()])
			if QA.has("qanight"):
				for tid in LiveFish.towns:
					print("Fishing day: plan ", tid, " ", f.trade_by.get(tid, {}).get("goods", {}).get("anchovies"), LiveFish.towns[tid].plan.landings.map(func(L): return [L.house, L.n, L.to, L.hour]), f.trade_by[tid].get("trips", []).filter(func(q): return q.good == "anchovies"))
			if QA.has("qapause"):
				pause_at = {"t": 100.0}
		var now := Coin.clock
		if start >= 0:
			for part: String in QA.arg("qafaster").split(",", false):   # --qafaster=95:fast,180:slow : the player changes the speed at those seconds of the day (T3-net; --fixed-fps 30)
				if now > float(part.get_slice(":", 0)):
					Growth.speed = part.get_slice(":", 1)
		_look(now, day, absf(now - last), start >= 0)
		last = now
		if start >= 0 and QA.arg("qasaveat") != "" and now >= float(QA.arg("qasaveat")):   # --qasaveat=150: saved as "fishmid" in the middle of the morning
			f.save_game("fishmid")
			_where("as saved")
			m.get_tree().quit()
			return
		if not pause_at.is_empty() and now > 100.0:             # on pause nothing moves
			pause_at = {}
			var sp := Growth.speed
			Growth.speed = "paused"
			for i in 3:
				await m.get_tree().process_frame
			var a := _boats().map(func(b): return [b.position.x, b.position.z, b.get_meta("crew").rowing.phase if b.has_meta("crew") else 0.0])
			for i in 30:
				await m.get_tree().process_frame
			print("Fishing day: paused, %s" % ("nothing moves" if str(a) == str(_boats().map(func(b): return [b.position.x, b.position.z, b.get_meta("crew").rowing.phase if b.has_meta("crew") else 0.0])) else "SOMETHING MOVES"))
			Growth.speed = sp
			last = Coin.clock
	var T1 := _sum()
	for k in B:
		var b: Dictionary = B[k]
		print("Fishing day: %s (%s, %.0f m): leaves %s, at its ground %s, turns for home %s, home %s; fish lands %s (%s); man ashore %s, child %s; fastest %.2f m/s, on the way %s s out and %s s back at %s and %s m/s; fishes %s s; the most aboard %d" % [k, b.how, b.metres,
			_c(b, "leaves"), _c(b, "there"), _c(b, "start"), _c(b, "home"), _c(b, "lands"), _apart(b), _c(b, "man"), _c(b, "child"), b.fast, _gap(b, "leaves", "there"), _gap(b, "start", "home"), _mean(b, "leaves", "there"), _mean(b, "start", "home"), _gap(b, "there", "start"), b.fish])
	var by := {}                                               # how many for each boat
	for e: String in faults:
		by[e.get_slice("fish:", 1).get_slice(" ", 0)] = int(by.get(e.get_slice("fish:", 1).get_slice(" ", 0), 0)) + 1
	print("Fishing day: faults by boat ", by)
	for e in faults.slice(0, int(QA.arg("faults", "40"))):
		print("Fishing day FAULT: ", e)
	print("Fishing day: %d faults in %d looks" % [_n_faults, frames])
	var bits := []
	for k in T1:
		if not k.begins_with("spoiled at"):
			bits.append("%s %d" % [k, int(T1[k]) - int(T0.get(k, 0))])
	print("Fishing day: the day's fish: ", ", ".join(bits))
	print("Fishing day: landed: ", str(_landed.values().map(func(x): return x[1])).hash(), " ", _landed.size(), " houses, ", str(_landed))
	m.get_tree().quit()


func _rich() -> void:
	for tid in Towns.ids():
		Towns.book(tid).purse = 99999
		for g in ["stone", "wood", "lime"]:
			Towns.book(tid).stock[g] = 999


func _fishers() -> Array:
	return f.plots.houses.filter(func(h): return h.kind != "annex" and f.trade.get("boats", {}).has(f.house_id(h)))


func _settle() -> void:
	f._boats_sig = ""
	f.refresh(false)
	for i in 40:
		await m.get_tree().process_frame
	LiveFish.towns.clear()                                      # (a new plan at the next look)
	f._live_sig = ""


func _anchovies() -> void:
	_rich()
	var A: Dictionary = Trades.cfg.trades.anchovy
	A.near_within = 9999.0
	A.shore_within = 9999.0
	A.carry_reach = 999.0
	var n := 0
	for h in _fishers():
		if n < 2:
			f.picked = h.m
			var why: String = f.choose_function("anchovy")
			print("Fishing day: an anchovy house at %s: %s" % [h.m, "yes" if why == "" else why])
			if why == "":
				n += 1
				for r in range(8, 60, 3):
					var done := false
					for k in 24:
						if f.place_service("anchovy_stall", (Towns.book(int(h.town)).at as Vector2) + Vector2.from_angle(TAU * k / 24.0) * r, true) == "":
							done = true
							break
					if done:
						print("Fishing day: its stall stands %d m from the well" % r)
						break
	f.close_picker()
	await _settle()
	print("Fishing day: anchovies %s; %s" % [str(f.trade.get("goods", {}).get("anchovies")), str(f.trade.get("why", []).filter(func(q): return str(q.get("good", "")) == "anchovies").map(func(q): return q.get("words")))])


func _ramp() -> void:
	_rich()
	for h in _fishers():
		var sp = f.shore_point(h.m)
		BoatRamp.done_at_once()                                    # N11: a ramp takes a day to build: not here
		var why: String = f.place_service("slipway", sp, true) if sp != null else "no shore"
		print("Fishing day: a ramp for the house at %s: %s" % [h.m, "yes" if why == "" else why])
		if why == "":
			break
	await _settle()


func _where(what: String) -> void:
	print("Fishing day: %s, %.2f s after dawn: %s" % [what, Coin.clock, ", ".join(_boats().map(func(b): return "%s (%.1f, %.1f) %s" % [b.get_meta("place", b.name), b.position.x, b.position.z, ("crewed" if b.get_meta("crew").manned() else "empty") if b.has_meta("crew") else "-"]))])


var _n_faults := 0
func _bad(t: float, what: String) -> void:
	_n_faults += 1
	faults.append("%s: %s" % [_hm(t), what])


func _boats() -> Array:
	return f.boats_node.get_children().filter(func(b): return not b.is_queued_for_deletion())


func _sum() -> Dictionary:
	var out := {}
	for tid in LiveFish.towns:
		for k in LiveFish.towns[tid].count:
			out[k] = int(out.get(k, 0)) + int(LiveFish.towns[tid].count[k])
	return out


var _landed := {}
var _seen := {}
func _look(now: float, day: float, dt: float, counted: bool) -> void:
	if dt <= 0.0 or dt > 60.0:
		return
	if QA.has("qawho") and f.movers != null and Engine.get_process_frames() % 20 == 0:
		print("Fishing day: ashore ", _hm(now), " ", f.movers.guests.filter(func(g): return g.kind in ["people", "child"]).map(func(g): return [g.kind, g.who, g.get("crew", "")]))
	var crews := _people()                                      # the clothes of everybody drawn as a man ashore
	var catch_ := f.boats_catch("fish") + f.boats_catch("tuna")
	for tid in LiveFish.towns:
		for L in (LiveFish.towns[tid] as Dictionary).get("plan", {}).get("landings", []):
			var h := str(L.house)
			if counted and bool(L.get("landed", false)) and not _landed.has(h) and not _seen.get("%s %d" % [h, Records.today], false):
				_landed[h] = [snappedf(now, 0.1), int(L.n) + (L.own as Array).size() + int(L.get("salted", 0))]
			for b in _boats():
				if str(b.get_meta("house", "")) == h.get_slice("#", 0) and bool(L.get("landed", false)):
					_note(b, "lands", now, day)
	for b: Node3D in _boats():
		var k := str(b.get_meta("place", b.name))
		var at := Vector2(b.position.x, b.position.z)
		var e: Dictionary = B.get_or_add(k, {"how": "?", "metres": 0.0, "fast": 0.0, "fish": 0, "was": at, "times": {}, "track": []})
		var sp := f.moorings().spot(k)
		e.how = str(sp.get("how", "ramp")) + (", by night" if b.has_meta("night") else "") + ("" if b.has_meta("crew") or b.has_meta("sailing") else ", no crew")
		var home: Vector2 = b.get_meta("home")
		var dry := b.has_meta("ramp") and float(b.get_meta("ramp_u", 0.0)) < 1.0 and float(b.get_meta("ramp_u", 0.0)) > 0.0 and at.distance_to(home) > 0.02
		var away := at.distance_to(home) > 0.12 and not b.has_meta("ramp") or b.has_meta("ramp") and not dry and float(b.get_meta("ramp_u", 0.0)) > 0.0 and at.distance_to(home) > 0.12
		var aboard: bool = b.has_meta("crew") and b.get_meta("crew").manned()
		var big: SailingBoat = b.get_meta("sailing") if b.has_meta("sailing") and TarNet.on() else null   # T3-net: a tartana's two men and two children
		if big != null:
			aboard = big.men() > 0
			if big.men() == 1 or aboard and big.children.filter(func(c): return c.visible).size() != 2:
				_bad(now, "%s with %d men and %d children" % [k, big.men(), big.children.filter(func(c): return c.visible).size()])
		e.metres = BoatRoutes.length(b.get_meta("trip", {}).get("way", b.get_meta("way", PackedVector2Array())))
		# the speed over the last second and a half of the day
		e.track.append([now, at])
		while e.track.size() > 2 and now - float(e.track[0][0]) > maxf(1.5, dt * 2.0):
			e.track.pop_front()
		if now > float(e.track[0][0]) and not dry:
			var way := 0.0
			for i in e.track.size() - 1:
				way += (e.track[i][1] as Vector2).distance_to(e.track[i + 1][1])
			if away:
				e.fast = maxf(e.fast, way / (now - float(e.track[0][0])))
		else:
			e.track = [[now, at]]
		var F := f.fishing_day().fishing(b)
		if away:
			_note(b, "leaves", now, day)
			if not F.is_empty() and F.now:
				_note(b, "there", now, day)
			if e.times.has("there") and (F.is_empty() or F.clock > F.until + 0.95 * float(FishTrips.cfg().turn)):
				_note(b, "start", now, day)
		var rest: bool = at.distance_to(e.was) < 0.001 and not away and (not dry or float(b.get_meta("ramp_u", 0.0)) <= 0.0)
		if e.times.has("leaves") and not e.times.has("home") and rest:
			_note(b, "home", now, day)
		e.was = at
		if b.has_meta("crew") or big != null:
			if away and not aboard:
				_bad(now, "%s is %.1f m from its place with nobody in it" % [k, at.distance_to(home)])
			e["sat"] = int(e.get("sat", 0)) + 1 if aboard and rest else 0   # (in the first look of a trip it has not moved a millimetre yet)
			if aboard and rest and e.sat > 1 and (F.is_empty() or F.clock < float(_plan(b).leave) - 1.0 or F.clock > float(_plan(b).home) + 1.0):
				_bad(now, "%s lies at its place with somebody aboard" % k)
			if aboard and dry and not b.has_meta("haul"):         # (P2: they get up, climb out and in while it runs up or floats off: tests/qa/haul_day.gd counts that)
				_bad(now, "%s slides on the land with somebody aboard" % k)
			var pairs := SailingBoat.families(BoatWays.key_of(b)) if big != null else [{"man": GozzoNew.clothes(int(b.get_meta("crew").place)), "child": GozzoNew.clothes(int(b.get_meta("crew").place) + 1)}]
			for i in pairs.size() * 2:
				var w: String = ["man", "child"][i % 2]
				var c: Vector3 = pairs[i / 2][w]
				var seen := crews.any(func(q): return q[1] == w and absf(q[0].r - c.x) + absf(q[0].g - c.y) + absf(q[0].b - c.z) < 0.002)
				if seen:
					_note(b, w, now, day)
					if aboard or away or dry:
						_bad(now, "the %s of %s is ashore while %s" % [w, k, "aboard too" if aboard else "the boat is %s" % ("away" if away else "on its way over the land")])
				if big == null and aboard and w == "child" and not b.get_meta("crew").child.visible and not b.get_meta("crew").child_up:
					_bad(now, "%s without its %s" % [k, w])
	for c in catch_:
		var hid := str(c.id).trim_prefix("boat:").get_slice("#", 0)
		for b in _boats():
			if hid.begins_with(str(b.get_meta("house", "-")) + ":") and Vector2(b.position.x, b.position.z).distance_to(c.at) < 0.1:
				var k := str(b.get_meta("place", b.name))
				B[k].fish = maxi(B[k].fish, int(c.n))


## A thing seen for the first time: the first after the boat last left counts, by the clock from dawn (a night boat's evening is below 0).
func _note(b: Node3D, what: String, now: float, day: float) -> void:
	var e: Dictionary = B.get(str(b.get_meta("place", b.name)), {})
	if e.is_empty():
		return
	var t := now - day if now > day * 0.8 else now
	if b.has_meta("night") and what == "leaves" and t >= 0.0 and not e.times.has("leaves"):
		return
	if not e.times.has(what) and (now > day * 0.8) == (b.has_meta("night") and t < 0.0):
		e.times[what] = t


func _plan(b: Node3D) -> Dictionary:
	return b.get_meta("trip", {"leave": 0.0, "home": 0.0})


## Everybody drawn on foot now: [their clothes, "man" or "child"], read from what the graphics card is given.
func _people() -> Array:
	var out := []
	var mv = f.movers
	if mv == null or not mv.visible:
		return out
	if DisplayServer.get_name() == "headless":                  # (without a window the graphics card's lists cannot be read back: what it would be given)
		for g in mv.guests:
			if g.who == "man" and g.kind in ["people", "child"]:
				out.append([g.look, "child" if g.kind == "child" else "man"])
		for t in mv.trips:
			if t.kind == "people" and t.who == "man" and Coin.clock >= float(t.start) and Coin.clock <= float(t.end):
				out.append([t.look, "man"])
		return out
	for kind in mv._mm:
		if not str(kind).begins_with("man"):
			continue
		for mi: MultiMeshInstance3D in mv._mm[kind]:
			if not mi.visible:
				continue
			for i in mi.multimesh.visible_instance_count if mi.multimesh.visible_instance_count >= 0 else mi.multimesh.instance_count:
				var tall := mi.multimesh.get_instance_transform(i).basis.y.length()
				out.append([mi.multimesh.get_instance_custom_data(i), "child" if tall < 0.85 else "man"])
	return out


func _c(b: Dictionary, k: String) -> String:
	return "-" if not b.times.has(k) else "%s (%.1f s)" % [_hm(float(b.times[k])), float(b.times[k])]


func _gap(b: Dictionary, a: String, z: String) -> String:
	return "-" if not b.times.has(a) or not b.times.has(z) else "%.0f" % (float(b.times[z]) - float(b.times[a]))


func _mean(b: Dictionary, a: String, z: String) -> String:
	return "-" if not b.times.has(a) or not b.times.has(z) else "%.2f" % (float(b.metres) / maxf(0.1, float(b.times[z]) - float(b.times[a])))


func _apart(b: Dictionary) -> String:
	return "-" if not b.times.has("home") or not b.times.has("lands") else "%.1f s after it is home" % (float(b.times.lands) - float(b.times.home))


static func _hm(s: float) -> String:
	var h := NewTime.hour_at(s)
	return "%02d:%02d" % [int(fposmod(h, 24.0)), int(fmod(fposmod(h, 24.0), 1.0) * 60.0)]
