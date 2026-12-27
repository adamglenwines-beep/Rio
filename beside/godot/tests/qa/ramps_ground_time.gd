extends RefCounted
## R2: what the ramps on open ground cost, on a save: a whole-town redraw, the ten calls a frame makes for people's feet, one look at what a flight
## could become. Works in an older version too (its lines without a ramp), so that old and new can take turns. In milliseconds, the middle of each:
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/ramps_ground_time.gd [--times=9]
const QA := preload("res://tests/qa/qa.gd")
var f


func run(m) -> void:
	for i in 20:
		await m.get_tree().process_frame
	f = m.field
	await _all(m, "no ramp")
	if f.ramps().has_method("on_ground"):
		for s in f.services:
			if not s.has("pad_y") or s.has("site"):
				continue
			for st in f.pad_flights_all(s):
				var took := []
				var r := {}
				for i in 5:
					f.ramps()._offers = {}
					var t := Time.get_ticks_usec()
					r = f.ramps().offer({"of": "pad", "at": st[2]})
					took.append((Time.get_ticks_usec() - t) / 1000.0)
				took.sort()
				print("RampTime one look at a flight: %.1f" % took[2])
				if r.has("o"):
					var k := {"of": "pad", "at": st[2]}
					f.ramps()._keep(k, r)
					Ramps.add(k)
		f.refresh(false)
		f.finish_steps()
		var took := []
		for i in 9:
			f.ramps()._ground_for = 0
			var t := Time.get_ticks_usec()
			f.ramps().on_ground()
			took.append((Time.get_ticks_usec() - t) / 1000.0)
		took.sort()
		print("RampTime %d ramps on open ground worked out anew: %.2f" % [f.ramps().on_ground().size(), took[4]])
		await _all(m, "with ramp")
	m.get_tree().quit()


func _all(m, name: String) -> void:
	var redraw := []
	var feet := []
	for i in int(QA.arg("times", "9")):
		var t := Time.get_ticks_usec()
		f.refresh(false)
		f.finish_steps()
		redraw.append((Time.get_ticks_usec() - t) / 1000.0)
		await m.get_tree().process_frame
		f._walk_frame = -1
		t = Time.get_ticks_usec()
		for k in 400:                                             # (as many people as walk about in a big town)
			var p: Vector2 = f.services[k % f.services.size()].at
			f.walk_y(p + Vector2(k % 17 - 8, k % 13 - 6))
		feet.append((Time.get_ticks_usec() - t) / 1000.0)
	redraw.sort()
	feet.sort()
	print("RampTime %s: a redraw of the whole town %.1f, 400 people's feet %.2f" % [name, redraw[redraw.size() / 2], feet[feet.size() / 2]])
