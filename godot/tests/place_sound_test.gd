extends SceneTree
## SOUND1: the sound of the place: each sound only when its thing is there, each stop, pause, 5x and 10x, a new game, a load, a town left, a church taken down, the off switch, nothing left over at closing. DEMO-SOUNDS1: gulls over the shore by day, now and then.
## The town here is a small one made up for the test (class Town); the island is the real one. Run from the repo root:
##   godot --headless --path godot -s tests/place_sound_test.gd

var fails := 0
var checks := 0


class Town extends RefCounted:
	var hour := 12.0
	var services := []
	var sites := []
	var plots := {"houses": []}
	var trees = null
	var movers = null
	var cam = null
	var _live_sig := ""
	var spots := {}
	func day_hour() -> float: return fposmod(hour, 24.0)
	func live_hour() -> float: return hour if hour >= 7.0 else hour + 24.0
	func live_spot(k: String, _T: Dictionary): return spots.get(k)
	func track_way(a: Vector2, b: Vector2) -> PackedVector2Array: return PackedVector2Array([a, b])


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


var T: Town
var P: PlacePlayer
var R: PlaceSound
var mid := Vector3.ZERO
var cam := Vector3.ZERO


func go(seconds: float, times := 1.0) -> void:
	for i in int(seconds * 10.0):
		R.look_round(mid, cam)
		P.step(0.1, times)


func view(p: Vector2, high: float, y := 0.0) -> void:
	mid = Vector3(p.x, y, p.y)
	cam = mid + Vector3(0, high, high * 0.3)


func lv(k: String) -> float:
	return float(R.level.get(k, 0.0))


func kinds() -> Array:
	return R.spots.map(func(s): return s.kind)


func playing() -> int:
	return P.find_children("*", "", true, false).filter(func(n): return (n is AudioStreamPlayer or n is AudioStreamPlayer3D) and not n.is_queued_for_deletion()).size()


func _initialize() -> void:
	DirAccess.remove_absolute(Music.FILE)
	Island.ready()
	Coin.ready()
	Play.ready()
	Towns.ready()
	NewTime.ready()
	RealCarry.ready()
	LiveFish.ready()
	BuildingWorks.ready()
	PlaceSound.ready()
	var C := PlaceSound.cfg
	T = Town.new()
	P = PlacePlayer.new()
	P.looking = false
	P.setup(T, null)
	root.add_child(P)
	await process_frame
	P.set_process(false)
	R = P.rules
	for k in C.mix:                                          # the files
		for f in (C.mix[k].files if C.mix[k] is Dictionary else []):
			var s = load("res://sounds/%s.ogg" % f)
			ok(s is AudioStreamOggVorbis and s.get_length() > 3.0, "loads: " + str(f))
			ok(FileAccess.get_file_as_string("res://sounds/licences.txt").contains(str(f) + ".ogg"), "its maker is named: " + str(f))
	for k in C.bell.kinds:
		ok(load("res://sounds/%s.ogg" % C.bell.kinds[k]) != null, "a bell for " + str(k))

	# the sea: the shore, a sheltered and an open one
	var shore := []                                           # [spot, how open]
	for a in 72:
		var d := Vector2.from_angle(TAU * a / 72.0)
		for m in range(20, 190, 2):
			if Island.coast((d * m).x, (d * m).y) > 0.0 and Island.coast((d * (m + 2)).x, (d * (m + 2)).y) <= 0.0:
				view(d * m, 6.0)
				R.look_round(mid, cam)
				R.look_round(mid, cam)
				shore.append([d * m, float(R.level["_o"])])
				break
	shore.sort_custom(func(a, b): return a[1] < b[1])
	print("shores looked at: %d, from %.2f to %.2f open" % [shore.size(), shore[0][1], shore[-1][1]])
	ok(shore.size() > 10 and shore[0][1] < 0.35 and shore[-1][1] > 0.8, "there are sheltered and open shores")
	Records.today = 1                                          # spring
	T.hour = 12.0
	view(shore[0][0], 6.0)
	go(4.0)
	ok(lv("cove") > 0.5 and lv("cove") > lv("open"), "a cove sounds sheltered")
	ok(P.loops.has("cove") and lv("far") == 0.0 and lv("wind") < 0.1, "close by there is no breath of the far sea and no wind")
	var near_cove := lv("cove")
	view(shore[-1][0], 6.0)
	go(4.0)
	ok(lv("open") > 0.5 and lv("open") > lv("cove"), "an open shore sounds open")
	view(shore[-1][0], 60.0)
	go(1.0)
	ok(lv("open") < 0.75 and lv("open") > 0.0, "further off it is quieter")
	view(shore[-1][0], 500.0)
	go(8.0)
	ok(lv("open") == 0.0 and lv("far") > 0.2 and lv("wind") > 0.3, "high above: only the wind and the sea as one breath")
	ok(not P.loops.has("cove") and not P.loops.has("open"), "what is silent has no player")
	var inland := Vector2.ZERO
	for x in range(-150, 150, 6):
		for z in range(-150, 150, 6):
			if Island.coast(x, z) > Island.coast(inland.x, inland.y):
				inland = Vector2(x, z)
	view(inland, 8.0, 5.0)
	go(8.0)
	ok(lv("open") + lv("cove") < near_cove * 0.35, "inland the sea is faint")

	# DEMO-SOUNDS1: gulls over the shore by day, with no boat landing
	var gull := func() -> float:
		var g := R.spots.filter(func(x): return x.kind == "shore_gulls")
		return float(g[0].near) if not g.is_empty() else 0.0
	var inland_gull: float = gull.call()
	view(shore[0][0], 6.0)
	go(1.0)
	var low: float = gull.call()
	view(shore[0][0], 160.0)
	go(1.0)
	var high: float = gull.call()
	print("shore gulls: %.2f by the shore, %.2f high over it, %.2f inland (%.0f m from the coast)" % [low, high, inland_gull, Island.coast(inland.x, inland.y)])
	ok(low > 0.7, "by the shore, low down: gulls are clear")
	ok(high > 0.0 and high < 0.35 and inland_gull < 0.3, "high up or inland: faint")
	view(shore[0][0], 6.0)
	for hr in [23.0, 2.0, 5.5, 19.5]:
		T.hour = hr
		go(0.5)
		ok(gull.call() == 0.0, "no gulls at %.1f in the night" % hr)
	var calls := func(seconds: float, times := 1.0) -> Array:        # [how many calls began, their pitches]
		var n := 0
		var pitch := []
		var was = P.spots.get("shore", {}).get("p")
		var on := 0.0
		for i in int(seconds * 10.0):
			if i % 40 == 0:
				R.look_round(mid, cam)
			P.step(0.1, times)
			var sp = P.spots.get("shore")
			if sp != null and sp.p != null and sp.p != was:
				n += 1
				pitch.append(sp.p.pitch_scale)
				on = 0.0
			was = sp.p if sp != null else null
			on += 0.1
			if was != null and on >= was.stream.get_length() / was.pitch_scale:
				was.stop()                                         # (without a sound card nothing ends by itself)
		return [n, pitch]
	T.hour = 10.0
	var ten: Array = calls.call(600.0)
	var G: Dictionary = C.shore_gulls
	var most := 600.0 / float(G.gap[0])
	var least := 600.0 / (float(G.gap[1]) + 9.0) - 1.0
	print("shore gulls: %d calls in 10 minutes by day (planned %.0f to %.0f), pitches %s" % [ten[0], least, most, str(ten[1].map(func(x): return snappedf(x, 0.01)))])
	ok(ten[0] >= least and ten[0] <= most, "by day, now and then: %d calls in 10 minutes" % ten[0])
	ok(ten[1].all(func(x): return x >= float(G.pitch[0]) and x <= float(G.pitch[1])) and ten[1].min() < ten[1].max(), "each call a little higher or lower")
	T.hour = 22.0
	ok(calls.call(120.0)[0] == 0, "none at night")
	T.hour = 12.0
	ok(calls.call(60.0, 0.0)[0] == 0, "none in a pause")
	G.on = false                                              # (the rest of this test counts what else is heard)
	go(2.0)
	view(inland, 8.0, 5.0)
	go(3.0)
	ok(R.spots.is_empty() and lv("people") == 0.0 and lv("cicadas") == 0.0 and lv("crickets") == 0.0 and P.ringing.is_empty(), "an empty place is quiet")
	var quiet := playing()

	# work
	var h := {"m": inland, "kind": "house"}
	T.plots.houses = [h]
	var hid := PlotField.house_id(h)
	BuildingWorks.list[hid] = {"level": 2, "left": float(BuildingWorks.cfg.days), "town": 0, "need": {}, "key": ""}
	BuildingWorks.version += 1
	go(3.0)
	ok(kinds() == ["stone"] and P.spots.size() == 1, "a house made bigger: stone")
	BuildingWorks.list[hid].left = 0.1 * float(BuildingWorks.cfg.days)
	go(1.0)
	ok(kinds() == ["wood"], "near its end: wood")
	BuildingWorks.list[hid].need = {"stone": 4}
	BuildingWorks.list[hid].key = BuildLive.order(0, "up", hid, inland, {"stone": 4})
	BuildLive.orders[BuildingWorks.list[hid].key].need = {"stone": 4}
	go(3.0)
	ok(kinds() == [] and P.spots.is_empty(), "it waits for its stone: silent")
	BuildingWorks.list[hid].need = {}
	BuildLive.reset()
	T.hour = 22.0
	go(3.0)
	ok(kinds() == [], "at night nobody works")
	T.hour = 12.0
	go(3.0)
	ok(kinds() == ["wood"], "by day they go on")
	go(2.0, 5.0)
	ok(P.spots.is_empty() and P.loops.has("cove") == (lv("cove") > 0.004), "at 5x: no hammers")
	go(2.0, 10.0)
	ok(P.spots.is_empty(), "at 10x neither")
	go(4.0)
	ok(P.spots.size() == 1, "at 1x they are back")
	go(2.0, 0.0)
	ok(P.spots.is_empty() and P.still == 1.0, "in a pause: none")
	BuildingWorks.reset()
	go(3.0)
	ok(kinds() == [] and P.spots.is_empty(), "the house is finished: silent")
	T.sites = [{"id": hid, "t": 5.0}]
	for i in 12:
		T.sites[0].t += 0.5
		go(0.1)
	ok(kinds() == ["stone"], "a new house goes up")
	T.sites[0].t = 5.0
	go(0.2)
	go(2.0)
	ok(kinds() == [], "it stands still (no stone has come): silent")
	T.sites = []
	var Steps := preload("res://scripts/step_works.gd")
	Steps.begin({"what": "stairs", "m": {}, "F": {"top": inland, "of": "ground"}})
	go(2.0)
	ok(kinds() == ["stone"], "stairs being laid")
	Steps.reset()
	go(2.0)
	ok(kinds() == [], "and done")

	# people, mules, boats
	var well := {"kind": "fountain", "at": inland, "y": 5.0, "town": 0}
	T.services = [well, {"kind": "fish_stall", "at": inland + Vector2(3, 0), "y": 5.0, "town": 0}]
	T.spots = {"stall:1": inland + Vector2(3, 0), "home:a": inland + Vector2(40, 0), "store:9": inland + Vector2(60, 0)}
	var tid := Towns.nearest_id(inland, T.services)
	var hour := T.live_hour()
	var walk := func(n: int) -> Array:
		var out := []
		for i in n:
			out.append({"who": "shopper", "carrier": "p%d" % i, "from": "home:a", "to": "stall:1", "left": hour - 1.0, "arrive": hour + 0.02})
		return out
	LiveFish.towns = {tid: {"loads": walk.call(3), "returns": [], "plan": {}}}
	go(4.0)
	ok(int(R.level["_n"]) == 3 and lv("people") == 0.0 and not P.loops.has("people"), "three people are no crowd")
	LiveFish.towns[tid].loads = walk.call(20)
	go(4.0)
	ok(int(R.level["_n"]) == 20 and lv("people") > 0.5 and P.loops.has("people"), "twenty at the stalls: a murmur")
	go(2.0, 0.0)
	ok(not P.loops.has("people") and P.loops.has("cove") == (lv("cove") > 0.004), "in a pause no voices")
	LiveFish.towns[tid].loads = walk.call(20).map(func(l): l.arrive = hour + 3.0; return l)
	go(5.0)
	ok(lv("people") == 0.0 and not P.loops.has("people"), "still on their way there: none")
	LiveFish.towns[tid].loads = [{"who": "mule", "carrier": "mule:0", "from": "stall:1", "to": "home:a", "left": hour - 0.05, "arrive": hour + 5.0}]
	go(2.0)
	ok(kinds() == ["hooves"], "a mule sets off close by")
	view(inland, 90.0, 5.0)
	go(2.0)
	ok(kinds() == [], "from high up no hooves")
	view(inland, 8.0, 5.0)
	LiveFish.towns[tid].loads = []
	LiveFish.towns[tid].plan = {"landings": [{"house": "a", "at": inland + Vector2(20, 0), "n": 4, "hour": hour, "ashore": hour}]}
	go(2.0)
	ok(kinds() == ["gulls"], "a boat lands its fish: gulls")
	Records.today = 13                                         # winter
	go(2.0)
	ok(kinds() == [], "no gulls in winter")
	LiveFish.towns[tid].plan.landings[0].n = 0
	Records.today = 1
	go(2.0)
	ok(kinds() == [], "a boat without fish: none")
	LiveFish.towns = {}

	# insects
	T.trees = Node3D.new()
	T.trees.set_script(preload("res://scripts/island_trees.gd"))
	T.trees._batches = [{"kind": "olive", "at": range(30).map(func(i): return inland + Vector2(i, 5))}]
	Records.today = 5                                          # summer
	T.hour = 14.0
	go(6.0)
	ok(lv("cicadas") > 0.8 and P.loops.has("cicadas") and lv("crickets") == 0.0, "summer's heat among trees: cicadas")
	T.trees._batches = []
	R._woods_of = 99
	go(6.0)
	ok(lv("cicadas") == 0.0, "no trees, no cicadas")
	T.trees._batches = [{"kind": "olive", "at": range(30).map(func(i): return inland + Vector2(i, 5))}]
	T.hour = 23.0
	go(6.0)
	ok(lv("crickets") > 0.5 and lv("cicadas") == 0.0, "a warm night: crickets")
	Records.today = 13
	go(6.0)
	ok(lv("crickets") == 0.0 and not P.loops.has("crickets"), "none in winter")
	T.hour = 14.0
	go(6.0)
	ok(lv("cicadas") == 0.0, "no cicadas in winter")
	Records.today = 1
	T.trees.free()
	T.trees = null

	# the bell
	var ring := func(at: float, times := 1.0) -> bool:        # the clock goes over that hour
		GameClock_set(times)
		T.hour = at - 0.1
		go(0.3, times)
		T.hour = at + 0.1
		go(0.3, times)
		var r := not P.ringing.is_empty()
		GameClock_set(1.0)
		return r
	ok(not ring.call(12.0), "no church, no bell")
	T.services.append({"kind": "chapel", "at": inland + Vector2(15, 0), "y": 5.0, "town": 0, "site": {}})
	ok(not ring.call(12.0), "a chapel still being built has none")
	T.services[-1].erase("site")
	ok(not ring.call(12.0, 5.0), "not at 5x")
	view(inland + Vector2(0, 0), 300.0, 5.0)
	ok(ring.call(12.0) and P.ringing.first, "its first time is heard from far off")
	P.ringing.p.stop()
	go(1.0)
	ok(P.ringing.is_empty(), "and then it is over")
	view(inland, 8.0, 5.0)
	ok(ring.call(float(C.bell.hours[2])) and not P.ringing.first, "in the evening it rings, no longer new")
	go(2.0, 0.0)
	ok(P.ringing.is_empty(), "a pause: it fades away")
	var once_more: float = Coin.hour(Feast.first_light() / float(Coin.cfg.rent.every_seconds))   # FEAST1: with the first light on the water
	ok(not ring.call(once_more), "at eight in the evening it is silent on every other day")
	Feast.plans = {1: {"lights": [{}]}}
	ok(not ring.call(once_more), "and when it is another town's evening")
	Feast.plans = {0: {"lights": [{}]}}
	ok(ring.call(once_more), "on the evening of the lights it rings once more")
	go(2.0, 0.0)
	Feast.forget()
	T.services.pop_back()
	ok(not ring.call(12.0), "the chapel is taken down: no bell")
	T.services.append({"kind": "church", "at": inland + Vector2(15, 0), "y": 5.0, "town": 0})
	PlaceSound.forget()
	go(0.2)
	ok(ring.call(12.0) and not P.ringing.first, "after loading, a church that stood before is not new")
	P.ringing.p.stop()
	go(1.0)

	# music, off, new game, town left
	view(shore[0][0], 6.0)
	go(5.0)
	var a := float(P.loops.cove.p[0].volume_db)
	P.music = Music.new()
	P.music.sounding = true
	go(5.0)
	var b := float(P.loops.cove.p[0].volume_db)
	ok(absf(b - a - float(C.music_db)) < 0.3 and P.loops.has("cove"), "while music plays it steps back and does not stop")
	P.music.sounding = false
	go(5.0, 0.0)
	b = float(P.loops.cove.p[0].volume_db)
	ok(absf(b - a - float(C.pause_db)) < 0.3, "in a pause the sea goes on, softly")
	P.music.free()
	P.music = null
	P.set_on(false)
	go(0.4)
	ok(playing() > 0 and float(P.loops.cove.p[0].volume_db) < b + 1.0 + absf(float(C.pause_db)), "off: it fades, it is not cut")
	go(1.5)
	ok(playing() == 0 and P.loops.is_empty() and P.spots.is_empty(), "off: no player is left")
	P.set_volume(0.35)
	var m := Music.new()
	m.set_volume(0.55)
	var again := PlacePlayer.new()
	ok(not again.on and is_equal_approx(again.volume, 0.35), "slider and switch are remembered")
	ok(is_equal_approx(float(Music.kept().volume), 0.55), "and the music's beside them")
	again.free()
	m.free()
	P.set_on(true)
	go(4.0)
	ok(P.loops.has("cove"), "on again")
	T.services = []                                            # a new game: nothing stands
	PlaceSound.forget()
	view(inland, 8.0, 5.0)
	go(8.0)
	ok(R.spots.is_empty() and lv("people") == 0.0 and P.ringing.is_empty() and playing() <= quiet, "a new game: only what the empty island has")

	# what it costs
	var t0 := Time.get_ticks_usec()
	for i in 900:
		R.look(mid, cam)
		P.step(0.016, 1.0)
		P.step(0.016, 1.0)
	print("place: %.1f microseconds a picture (the empty town of this test)" % ((Time.get_ticks_usec() - t0) / 1800.0))
	P.free()
	await process_frame
	DirAccess.remove_absolute(Music.FILE)
	print("place_sound: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func GameClock_set(times: float) -> void:
	Growth.speed = {1.0: "slow", 5.0: "fast", 10.0: "fastest", 0.0: "paused"}[times]
