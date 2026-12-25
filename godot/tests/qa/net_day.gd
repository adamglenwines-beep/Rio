extends "res://tests/qa/fishing_day.gd"
## H2: a whole day of a saved town, read from what is really drawn: how often each man throws his net, how fast the boat moves while the net is in
## the water, whether a boat is home or on its way with its net out, whether two near each other throw at the same moment. No window needed:
##   godot --headless --fixed-fps 12 --path godot -- --play --plotdraw --askplots --net --qasave=late --qa=res://tests/qa/net_day.gd
## --qaspeed=fast (or fastest; then --fixed-fps 30): the same at a faster game speed. The rest as fishing_day.gd.

var N := {}                             # boat -> what was seen of its net
var _throws := []                       # [boat, when in real seconds, where]
var _real := 0.0


func run(m_) -> void:
	m = m_
	m.get_tree().process_frame.connect(_net_look)
	m.tree_exiting.connect(_net_sum)
	await super(m_)


func _net_look() -> void:
	var dt: float = m.get_process_delta_time()
	_real += dt
	for b: Node3D in _boats():
		if not b.has_meta("crew") or (b.get_meta("crew") as GozzoNew).net == null:
			continue
		var g: GozzoNew = b.get_meta("crew")
		var th: NetThrow = g.net.throw
		var k := str(b.get_meta("place", b.name))
		var e: Dictionary = N.get_or_add(k, {"throws": 0, "was_t": -1.0, "was": b.position, "drift": 0.0, "fastest": 0.0, "no_room": 0, "looks": 0, "skips": 0, "late": 0.0, "up": 0.0, "lay": false, "vain": 0})
		if g.rowing.aboard and e.lay and not g.rowing.lay and th.t < 0.0 and e.was_t < 0.0:
			e.vain += 1                                             # the oars laid in, and out again without a throw
		e.lay = g.rowing.aboard and g.rowing.lay
		if g.rowing.aboard and th.t >= 0.0:
			var rel := float(th.times.release)
			e.up += dt
			if e.was_t < rel and th.t >= rel and th.t - e.was_t < 3.0:
				e.throws += 1
				_throws.append([k, _real, Vector2(b.position.x, b.position.z)])
			if e.was_t >= 0.0:
				var step: float = th.t - e.was_t
				if step > 0.0:
					e.fastest = maxf(e.fastest, step / dt)
				if step > dt * 3.0:
					e.skips += 1
			if th.wet() and e.was_t >= 0.0:
				e.drift = maxf(e.drift, Vector2(b.position.x - e.was.x, b.position.z - e.was.z).length() / dt)
			if g.net._held:
				e.late += dt
		elif not g.rowing.aboard and e.was_t >= 0.0 and e.was_t < float(th.times.end) - 1.0:
			e.skips += 1
			print("Net day: %s is home in the middle of it (%.1f)" % [k, e.was_t])
		if g.rowing.aboard and g.net._fishing:
			e.looks += 1
			e.no_room += 0 if g.net.may else 1
		e.was_t = th.t if g.rowing.aboard else -1.0
		e.was = b.position


func _net_sum() -> void:
	var near := INF
	for i in _throws.size():
		for j in range(i + 1, _throws.size()):
			if _throws[i][0] != _throws[j][0] and (_throws[i][2] as Vector2).distance_to(_throws[j][2]) < float(NetThrow.cfg.throwing.near):
				near = minf(near, absf(_throws[i][1] - _throws[j][1]))
	for k in N:
		var e: Dictionary = N[k]
		print("Net day: %s: %d throws, on his feet %.0f s, at most %.2f times his natural speed, the boat moves %.2f m/s at most with the net out, %d jumps, held back by the net %.1f s, oars laid in for nothing %d times%s" % [k, e.throws, e.up, e.fastest, e.drift, e.skips, e.late, e.vain,
			", no room for the net" if e.looks > 0 and e.no_room > e.looks / 2 else ""])
	print("Net day: %d throws in %.0f s; the nearest two of neighbours %.1f s apart" % [_throws.size(), _real, near])
