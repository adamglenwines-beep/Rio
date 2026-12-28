extends RefCounted
## R2: how many flights from a raised piazza down to open ground can be made into a ramp, and what the Logistics tool says of the others.
## First the town as it stands (a save with --qasave=<slot>). With --around: also a new well tried in many places on the island of the game, one
## at a time (off the springs too), each in a game of its own with nothing else in it but (--lane) a short lane that comes to the foot of its steps at a slant.
##   godot --headless --path godot -- --play --plotdraw --askplots --qasave=late --qa=res://tests/qa/ramps_ground_count.gd [--around] [--lane] [--from=0 --to=60] [--every=9]
const QA := preload("res://tests/qa/qa.gd")
var f: PlotField
var tally := {}


func run(m) -> void:
	for i in 10:
		await m.get_tree().process_frame
	f = m.field
	RampTool.RampGround.tell = QA.has("tell")
	print("GROUND the town as it stands")
	for s in f.services:
		if s.has("pad_y") and not s.has("site"):
			_look(s)
	_say()
	if QA.has("around"):
		tally = {}
		await _around(m)
		_say()
	m.get_tree().quit()


func _say() -> void:
	for k in tally:
		print("GROUND %s: %d" % [k, tally[k]])


func _look(s: Dictionary) -> void:
	for st in f.pad_flights_all(s):
		var since := Time.get_ticks_usec()
		var r: Dictionary = f.ramps().offer({"of": "pad", "at": st[2]})
		var ms := (Time.get_ticks_usec() - since) / 1000.0
		var got := ""
		if r.has("why"):
			got = "refused: " + str(r.why)
		else:
			got = "1 in 5 or gentler" if float(r.grade) <= float(Ramps.cfg.easy) + 0.001 else "steeper, to 1 in 4"
		tally[got] = int(tally.get(got, 0)) + 1
		print("  steps at %s, %.2f m down: %s (%.1f ms)" % [(st[2] as Vector2).snapped(Vector2(0.1, 0.1)), float(s.pad_y) - float(st[1]),
			r.why if r.has("why") else "%.1f m, 1 in %s, turned %d slant %.2f, %.1f m clear, wall %.1f m, foot aslant %.2f, meets %s" % [r.long, Ramps.one_in(r.grade), int(r.turn), float(r.slant), float(r.clear), float(r.deep), float(r.tilt), str(r.met)], ms])


func _around(m) -> void:
	var every := float(QA.arg("every", "9"))
	var spots := []
	f.new_game()
	for x in range(-24, 25):
		for z in range(-24, 25):
			spots.append(Vector2(x, z) * every)
	spots = spots.filter(func(p: Vector2) -> bool:
		var lo := INF
		var hi := -INF
		for a in 12:
			var h := PlotField.height_raw(p.x + cos(TAU * a / 12.0) * 9.0, p.y + sin(TAU * a / 12.0) * 9.0)
			lo = minf(lo, h)
			hi = maxf(hi, h)
		return lo > 0.4 and hi - lo > 1.5 and hi - lo < 7.0)
	print("GROUND %d places that slope" % spots.size())
	var a := int(QA.arg("from", "0"))
	var b := mini(spots.size(), int(QA.arg("to", "60")))
	var step := maxi(1, spots.size() / maxi(1, b))
	for i in range(a, b):
		var p: Vector2 = spots[(i * step) % spots.size()]
		f.new_game()
		Households.cfg.springs[PlotField.land] = [[p.x, p.y]]      # (a well needs a spring: here there is one wherever it is tried)
		var why: String = f.place_service("fountain", p)
		if why != "" or f.services.is_empty():
			tally["(no well there: %s)" % why] = int(tally.get("(no well there: %s)" % why, 0)) + 1
			continue
		f.refresh()
		f.finish_steps()
		if f.services.is_empty() or not f.services[-1].has("pad_y"):
			tally["(a well on the ground as it is)"] = int(tally.get("(a well on the ground as it is)", 0)) + 1
			continue
		var s: Dictionary = f.services[-1]
		if QA.has("lane") and not f.pad_flights_all(s).is_empty():
			var st: Array = f.pad_flights_all(s)[0]
			var way: Vector2 = (st[3] as Vector2).rotated(1.15 if i % 2 == 0 else -1.15)
			f.plots.add_path([(st[0] as Vector2) + way * 0.4, (st[0] as Vector2) + way * 16.0], false)
			f.refresh()
			f.finish_steps()
		_look(s)
		if i % 10 == 0:
			await m.get_tree().process_frame
