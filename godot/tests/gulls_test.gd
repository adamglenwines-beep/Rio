extends SceneTree
## GULL1: how the gulls fly and where they sit, without a town: three to seven behind a boat with fish, gone when it is ashore, none at night, none through a sail, a hull or a house, no jumps, long glides and leaning
## turns both ways round, one at the water, one beside the mast; those that sit, fly up when their place is gone; a pause; 10x; the same each time.
##   godot --headless --path godot -s tests/gulls_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


## A house, 14 metres high, from (20, -10) to (32, 10); the rest is sea.
func _top(c: Vector2i) -> float:
	var p := Vector2(c) * Gulls.CELL
	return 14.0 if p.x > 16.0 and p.x < 32.0 and p.y > -14.0 and p.y < 10.0 else -INF


func _flock(at: Vector2, vel: Vector2, n: int, kind := "tartana") -> Dictionary:
	return {"at": at, "vel": vel, "bow": Vector2(0, 1), "kind": kind, "n": n, "side": 1.0}


func _initialize() -> void:
	Gulls.ready()
	for x in 60:
		var n := Gulls.many(1 + x % 30, "boat %d" % x)
		ok(n >= 3 and n <= 7, "three to seven, not %d" % n)
	ok(Gulls.many(0, "a") == 0, "no fish, no gulls")
	ok(not Gulls.fishy({"n": 14, "good": "bread", "park": "house"}) and Gulls.fishy({"n": 3, "park": "beach"}) and Gulls.fishy({"n": 3, "good": "anchovies", "park": "berth"}), "only fish draws them")
	ok(not Gulls.by_day(22.0) and not Gulls.by_day(27.0) and not Gulls.about(5.0, 0.0) and Gulls.by_day(12.0) and Gulls.about(12.0, 1.0) and Gulls.about(12.0, 0.0), "by day only")
	for kind in ["tartana", "gozzo", "leudo"]:
		_follow(kind, 1.5, 1.0)
	_follow("gozzo", 0.0, 1.0)
	_follow("tartana", 15.0, 10.0)
	_sit()
	_homeless()
	_same()
	print("gulls: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _follow(kind: String, speed: float, times: float) -> void:
	var says := "%s at %.1f m/s: " % [kind, speed]
	var R := Gulls.new()
	R.top = _top
	R.times = times
	var at := Vector2(6, -120 if speed < 5.0 else -900)
	var dt := 1.0 / 30.0
	var was := {}
	var flying := 0
	var glides := 0
	var left := 0
	var right := 0
	var low := 99.0
	var modes := {}
	var most_away := 0.0
	var inside := 0
	var sink := 0
	var jump := 0.0
	var how := ""
	var where := ""
	for i in 30 * 120:
		at += Vector2(0, speed) * dt
		R.flocks = {"b": _flock(at, Vector2(0, speed), 6, kind)}
		if R.solids.is_empty():
			R.solids = [{"at": at, "bow": Vector2(0, 1), "kind": kind, "free": 1.0}]
		R.solids[0].at = at                                     # (always the same one, as gulls_view.gd has it)
		R.step(dt)
		for b in R.birds:
			if b.fade <= 0.0:
				continue
			modes[b.mode] = int(modes.get(b.mode, 0)) + 1
			flying += 1
			glides += 1 if b.amp < 0.05 else 0
			left += 1 if b.bank > 0.2 else 0
			right += 1 if b.bank < -0.2 else 0
			low = minf(low, b.pos.y)
			if R._held(b.pos).length() > 0.45:
				inside += 1
				where = "%s %s from the boat, %.2f s old" % [b.mode, b.pos - Vector3(at.x, 0, at.y), b.fade]
			var c := Vector2i(floori(b.pos.x / Gulls.CELL), floori(b.pos.z / Gulls.CELL))
			sink += 1 if b.pos.y < _top(c) + 1.0 else 0
			if b.fade >= 1.0 and i > 600:
				most_away = maxf(most_away, Vector2(b.pos.x, b.pos.z).distance_to(at))
			if was.has(b):
				var j: float = (b.pos - was[b] - Vector3(b.carry.x, 0, b.carry.y) * dt).length() / dt
				if j > jump:
					jump = j
					how = "%s %s to %s" % [b.mode, was[b], b.pos]
			was[b] = b.pos
	print("  %sglides %d%%, leans left %d%% right %d%%, lowest %.2f m, furthest %.0f m, quickest %.1f m/s, held off %d times, %s" % [says, 100 * glides / flying, 100 * left / flying, 100 * right / flying, low, most_away, jump, R.pushed, modes])
	ok(R.birds.size() == 6, says + "six of them")
	ok(inside == 0, says + "none in a sail or a hull (%d: %s)" % [inside, where])
	ok(sink == 0, says + "none in the house (%d)" % sink)
	ok(low > 0.05, says + "none under water")
	ok(jump < 16.0, says + "no jumps (%.1f m/s: %s)" % [jump, how])
	ok(glides * 2 > flying, says + "more gliding than beating")
	ok(left * 12 > flying and right * 12 > flying, says + "round both ways")
	ok(most_away < 45.0, says + "they stay with it (%.0f m)" % most_away)
	if speed < 5.0:
		ok(modes.has("touch"), says + "one drops to the water")
		ok(modes.has("hang"), says + "one hangs beside the mast")
	# a pause
	var before := R.birds.map(func(b): return [b.pos, b.yaw, b.phase])
	R.step(0.0)
	ok(before == R.birds.map(func(b): return [b.pos, b.yaw, b.phase]), says + "still in a pause")
	# the fish is ashore
	R.flocks = {}
	var secs := 0.0
	var steps := 0.0
	var faded := {}
	while not R.birds.is_empty() and secs < 60.0:
		R.step(dt)
		secs += dt
		for b in R.birds:
			steps = maxf(steps, absf(b.fade - float(faded.get(b, b.fade))))
			faded[b] = b.fade
	ok(secs > (6.0 if times < 2.0 else 1.5) and secs < 26.0, says + "they go when it is ashore (%.0f s)" % secs)
	ok(steps < 0.05, says + "softly")


func _sit() -> void:
	var R := Gulls.new()
	R.top = _top
	var P := {"at": Vector3(26, 13.0, 0), "from": Vector3(26, 18.0, 7), "yaw": 1.0}
	var Q := {"at": Vector3(-20, 2.3, 0), "from": Vector3(-27, 6.8, 0), "yaw": 1.0}
	R.perches = {"roof": P, "pier": Q}
	R.step(0.03, true)
	ok(R.birds.size() == 2 and R.birds.all(func(b): return b.mode == "sit" and b.fold == 1.0), "they sit there already when one comes to look")
	ok(absf(R.birds[0].pos.y - 13.0 - Gulls.foot()) < 0.001, "on their feet")
	var seen := {}
	var jump := 0.0
	var was := R.birds.map(func(b): return b.pos)
	for i in 30 * 400:
		R.step(1.0 / 30.0)
		for k in 2:
			var b: Gulls.Bird = R.birds[k]
			seen[b.mode] = int(seen.get(b.mode, 0)) + 1
			jump = maxf(jump, b.pos.distance_to(was[k]) * 30.0)
			was[k] = b.pos
	print("  those that sit: ", seen, ", quickest %.1f m/s" % jump)
	ok(seen.get("sit", 0) > seen.get("loop", 0) and seen.has("rise") and seen.has("land"), "they sit most of the time, take a turn and come back: %s" % seen)
	ok(jump < 16.0, "no jumps up or down (%.1f)" % jump)
	# its house changes
	for i in 30 * 60:
		R.step(1.0 / 30.0)
		if R.birds[0].mode == "sit":
			break
	R.perches.erase("roof")
	R.step(0.03)
	ok(R.birds[0].mode == "rise", "it flies up when its house changes, not left in the air")
	for i in 30 * 40:
		R.step(1.0 / 30.0)
	ok(R.birds.size() == 1, "and is gone")
	R.perches = {}
	for i in 30 * 40:
		R.step(1.0 / 30.0)
	ok(R.birds.is_empty(), "in the evening they all go")
	R.perches = {"pier": Q}
	R.step(0.03)
	ok(R.birds.size() == 1 and R.birds[0].mode != "sit" and R.birds[0].fade < 0.1, "in the morning they come flying")
	var t := 0
	while R.birds[0].mode != "sit" and t < 3000:
		R.step(1.0 / 30.0)
		t += 1
	ok(R.birds[0].mode == "sit", "and sit down (%.0f s)" % (t / 30.0))


## A boat goes and another comes in the same picture, while gulls are still on their way to the first one.
func _homeless() -> void:
	var R := Gulls.new()
	R.top = _top
	R.flocks = {"a": _flock(Vector2.ZERO, Vector2.ZERO, 5)}
	R.step(0.01)
	var late := R.birds.filter(func(b): return b.wait > 0.0)
	ok(not late.is_empty(), "some are still on their way")
	R.flocks = {"b": _flock(Vector2(0, 40), Vector2.ZERO, 5)}
	for b in late:
		b.wait = 0.001
	R.step(0.03)
	ok(late.all(func(b): return b.mode == "gone"), "whose boat is gone, goes away")
	for i in 300:
		R.step(0.1)
	ok(R.birds.size() == 5 and R.birds.all(func(b): return b.home == "b"), "only the new boat's gulls are left")


func _same() -> void:
	var ends := []
	for k in 2:
		var R := Gulls.new()
		R.top = _top
		for i in 900:
			R.flocks = {"b": _flock(Vector2(0, i * 0.05), Vector2(0, 1.5), 5)}
			R.step(1.0 / 30.0)
		ends.append(R.birds.map(func(b): return b.pos))
	ok(ends[0] == ends[1], "the same each time")
	var R := Gulls.new()
	R.top = _top
	for key in ["a", "b", "c"]:
		R.flocks[key] = _flock(Vector2(0, 40.0 * R.flocks.size()), Vector2.ZERO, 7)
	for i in 300:
		R.step(1.0 / 30.0)
	var t := Time.get_ticks_usec()
	for i in 600:
		R.step(1.0 / 30.0)
	print("  21 gulls: %.0f microseconds a picture here" % ((Time.get_ticks_usec() - t) / 600.0))
