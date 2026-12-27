class_name AnglerShow
extends Node3D
## N1 (28 Dec 2026): the men who fish from the shore with a rod, drawn (angler_man.gd) by what the rules say of them (angling.gd). Who is far from view costs nothing a frame: every
## so many tenths of a second it is asked who is near, and only those are looked at in between. On his way there, with his fish and home again he is one of the town's walkers (LiveView).

var field: PlotField
var men := {}                          # "<house>#rod|i" -> {"T", "L", "i", "node": AnglerMan or null, "at": Vector3, "near", "does", "t" (seconds into his movement), "next" (until he casts again), "there"}
var near := []                         # those near enough to be drawn
var ran := 0                           # how many were worked out in the last frame (for the test)
var _plans := -1
var _look := 0.0
var _clock := 0.0


func _process(delta: float) -> void:
	if not LiveFish.on() or not RealCarry.on:
		if not men.is_empty():
			forget()
		return
	if _plans != LiveFish.plans:
		_plans = LiveFish.plans
		_read()
	ran = 0
	if men.is_empty():
		return
	_look -= delta
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var eye := cam.global_position
	var all := _look <= 0.0
	if all:
		_look = float(RodPose.cfg.seen.look)
		_who_is_near(eye)
	if near.is_empty():
		return
	var real := field._sea_real                                # (0 in a pause)
	_clock += real
	var hour := field.live_hour()
	for m in near:
		m.since += real
		if m.close or all:                                       # those too far off for a movement to be seen: only when it is asked who is near
			_step(m, hour, m.since, eye)
			m.since = 0.0
			ran += 1


func forget() -> void:
	for k in men:
		if men[k].node != null:
			men[k].node.queue_free()
	men = {}
	near = []


## The plan for the day was made (again): who fishes with a rod now.
func _read() -> void:
	var now := {}
	for tid in LiveFish.towns:
		var T: Dictionary = LiveFish.towns[tid]
		for L in T.get("plan", {}).get("landings", []):
			if str(L.get("park", "")) != "shore":
				continue
			for i in (L.men as Array).size():
				var key := "%s|%d" % [str(L.house), i]
				var p: Vector2 = L.men[i].at
				var at := Vector3(p.x, float(L.men[i].y), p.y)
				var m: Dictionary = men.get(key, {})
				if not m.is_empty() and (m.at as Vector3).distance_to(at) > 0.1:   # (another place: drawn afresh)
					if m.node != null:
						m.node.queue_free()
					m = {}
				if m.is_empty():
					m = {"node": null, "does": "", "t": 0.0, "next": 0.0, "there": -1.0, "rng": RandomNumberGenerator.new()}
					m.rng.seed = hash(key)
				m.merge({"T": T, "L": L, "i": i, "at": at, "asked": 0, "asked_at": 0.0, "ends": 0.0, "since": 0.0, "close": true, "me": "p%d:%s" % [1 if i == 0 else i + 10, str(L.house)], "free": 0.0}, true)
				now[key] = m
	for k in men:
		if not now.has(k) and men[k].node != null:
			men[k].node.queue_free()
	men = now
	_look = 0.0


func _who_is_near(eye: Vector3) -> void:
	near = []
	var most := float(RodPose.cfg.seen.man)
	for k in men:
		var m: Dictionary = men[k]
		var on: bool = (m.at as Vector3).distance_squared_to(eye) < most * most
		if on and m.node == null:
			var d: Vector2 = m.L.men[m.i].dir
			var stands := Transform3D(Basis(Vector3.UP, atan2(d.x, d.y)), m.at)
			var stick := stands * AnglerMan.fork_at()
			var node := AnglerMan.make(Angling.clothes(str(m.L.house), m.i), maxf(0.1, m.at.y), clampf(m.at.y - PlotField.height(stick.x, stick.z), 0.0, 1.5))
			node.transform = stands
			add_child(node)
			m.node = node
			m.there = -1.0
		elif m.node != null:
			m.node.visible = on
			if not on:
				m.there = -1.0                                    # (when he comes into view again he is as he should be, he does not fade in)
		m.close = (m.at as Vector3).distance_to(eye) < float(RodPose.cfg.seen.moves)
		if on:
			near.append(m)
			(m.node as AnglerMan).shade(m.close)


func _step(m: Dictionary, hour: float, real: float, eye: Vector3) -> void:
	m.asked -= 1
	var free: float = m.T.busy.get(m.me, 0.0)
	if m.asked <= 0 or hour >= m.ends or hour < m.asked_at or free != m.free:      # what he does lasts for hours: asked again only now and then, and when it is over
		m.s = Angling.now(m.T, m.L, m.i, hour)
		m.asked = 30
		m.free = free
		m.asked_at = hour
		m.ends = float(m.s.get("to", INF))
		m.fish_at = _next_fish(m, hour, m.s) if m.s.does == "fishing" else INF
	var s: Dictionary = m.s
	var M: Dictionary = RodPose.cfg.moves
	var here: bool = s.does == "fishing"
	if m.there < 0.0:
		m.there = 1.0 if here else 0.0
		m.does = "idle"
		m.next = m.rng.randf_range(2.0, float(M.casts[0]))
	m.there = move_toward(m.there, 1.0 if here else 0.0, real / float(M.fades))
	var far: float = eye.distance_to(m.at)
	var S: Dictionary = RodPose.cfg.seen
	var pace := clampf(field._sea_fast, 1.0, float(M.fast))
	m.t += real * pace
	if m.does != "idle" and m.t >= float(RodPose.clips[m.does].seconds):
		m.t = float(M.again) if m.does == "catch" else 0.0
		m.does = "cast" if m.does == "catch" else "idle"          # after a fish the line goes out again, from where he has the rod
		m.next = m.rng.randf_range(float(M.casts[0]), float(M.casts[1]))
	if here and m.does != "catch":
		var secs := float(RodPose.clips.catch.seconds)
		var left: float = (m.fish_at - NewTime.real_at(hour)) / maxf(0.01, field._sea_fast) * pace   # as long as his movement has
		if left <= secs and left > secs - 1.0:
			m.does = "catch"
			m.t = secs - left
		elif m.does == "idle":
			m.next -= real
			if m.next <= 0.0 and left > secs + float(RodPose.clips.cast.seconds):
				m.does = "cast"
				m.t = 0.0
	var row := RodPose.row_at(m.does, m.t if far < float(S.moves) or m.does == "catch" else 0.0) if m.there > 0.0 else 0.0
	(m.node as AnglerMan).show_as(row, m.there, s.does in ["fishing", "carrying"], far < float(S.line), _clock)


## The second of the day at which he has his next fish in the basket: the town's when it comes ashore by the rules, his family's just before he goes home.
func _next_fish(m: Dictionary, hour: float, s: Dictionary) -> float:
	var lands := LiveFish.lands(m.L)
	return NewTime.real_at(lands if hour < lands and lands < float(s.to) else float(s.to))
