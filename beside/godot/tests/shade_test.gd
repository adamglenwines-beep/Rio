extends SceneTree
## D8: the shade by day (data/look.json s1, Look.shade_at): full at noon, on its way back at 4 pm, and in the evening and at night exactly
## the numbers of the step before it.
##   godot --headless --path godot -s tests/shade_test.gd
var n := 0
var bad := 0


func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)


## How high the sun stands at this hour (as main.gd _apply_time has it).
func height(hour: float) -> float:
	return sin((hour - 6.0) / 12.0 * PI)


func same(a: Dictionary, b: Dictionary) -> bool:
	for k in b:
		if k == "low_sun":
			continue
		if b[k] is Color:
			if not (a[k] as Color).is_equal_approx(b[k]):
				return false
		elif not is_equal_approx(float(a[k]), float(b[k])):
			return false
	return true


func _init() -> void:
	Look.ready()
	var st: Array = Look.cfg.s1.steps
	var now := int(Look.cfg.s1.step)
	ok(Look.shade == now and str(st[now].name) == "deeper, less blue", "the game opens with the new shade (%s)" % str(st[Look.shade].name))
	var full: Dictionary = Look._shade_full(st[now])
	var before: Dictionary = Look._shade_full(st[int(st[now].low_sun.step)])
	ok(str(st[int(st[now].low_sun.step)].name).begins_with("softer"), "when the sun is low it is the step of before")
	for hour: float in [9.3, 10.5, 12.0, 14.7]:
		ok(same(Look.shade_at(height(hour)), full), "at %.1f all of it" % hour)
	for hour: float in [0.0, 5.0, 6.0, 7.2, 17.0, 17.3, 18.0, 21.5]:
		ok(same(Look.shade_at(height(hour)), before), "at %.1f nothing of it" % hour)
	var four := Look.shade_at(height(16.0))
	for k in ["ambient", "fill", "sun", "colour", "strength", "in_sun"]:
		var lo := minf(float(full[k]), float(before[k]))
		var hi := maxf(float(full[k]), float(before[k]))
		ok(float(four[k]) > lo and float(four[k]) < hi, "at 4 pm %s is on its way back (%.3f, between %.3f and %.3f)" % [k, float(four[k]), lo, hi])
	# it goes back gently: no jump from one quarter of an hour to the next, and mornings as evenings
	var most := 0.0
	for q in range(24, 72):
		most = maxf(most, absf(float(Look.shade_at(height(q * 0.25)).ambient) - float(Look.shade_at(height(q * 0.25 + 0.25)).ambient)) / absf(float(full.ambient) - float(before.ambient)))
	ok(most < 0.25, "no jump: at most %.0f %% of the way in a quarter of an hour" % (most * 100.0))
	ok(same(Look.shade_at(height(8.0)), Look.shade_at(height(16.0))), "8 am is as 4 pm")
	# darker than before, and no bluer
	ok(float(full.ambient) < float(before.ambient) and float(full.fill) < float(before.fill), "the shade is darker by day")
	var a: Color = full.shade_colour
	var b: Color = before.shade_colour
	ok(a.b / (a.r + a.g + a.b) < b.b / (b.r + b.g + b.b), "and less blue")
	# every other step stays reachable and has every number
	for i in st.size():
		Look.shade = i
		var s := Look.shade_at(1.0)
		ok(["ambient", "fill", "bounce", "sun", "blur", "colour", "strength", "reach", "power", "in_sun", "shade_colour", "sun_colour"].all(func(k): return s.has(k)), "step %d (%s) has every number" % [i, str(st[i].name)])
		if i != now:
			ok(is_equal_approx(float(s.strength), 2.2) and is_equal_approx(float(s.colour), 1.22) and is_equal_approx(float(s.bounce), float(s.fill)), "step %d is as it was" % i)
	Look.shade = now
	print("Shade tests: %d checks, %d failed" % [n, bad])
	quit(1 if bad > 0 else 0)
