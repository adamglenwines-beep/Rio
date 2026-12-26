extends SceneTree
## Plan W1: the water line (scripts/water_line.gd; the measure is households.gd's own).
##   godot --headless --path . -s tests/water_line_test.gd
const H := preload("res://scripts/households.gd")
const W := preload("res://scripts/water_line.gd")
var n := 0
var bad := 0

func ok(c: bool, what: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL: ", what)

## A straight lane from x0 to x1 at z = 0, a point every metre; rise = metres climbed per metre along.
func lane(x0: float, x1: float, rise := 0.0) -> Dictionary:
	var pts := []
	var ys := []
	var k := int(absf(x1 - x0))
	for i in k + 1:
		pts.append(Vector2(lerpf(x0, x1, float(i) / k), 0.0))
		ys.append(rise * i)
	return {"pts": pts, "ys": ys}

func _init() -> void:
	H.ready()
	W.ready()
	var reach := float(H.cfg.needs.water.reach)
	ok(W.reach() == reach and W.kinds() == H.cfg.needs.water.from, "the water line reads the water need's own reach (%.0f) and its own list of buildings %s: no second measure" % [reach, str(W.kinds())])
	ok(W.on() and bool(W.cfg.on), "the rule is on in the data")
	W.off = true
	ok(not W.on(), "--nowaterline switches it off")
	W.off = false
	ok(W.in_reach(reach) and not W.in_reach(reach + 0.01) and not W.in_reach(INF), "a spot exactly at the reach is in; a step further, or cut off from every well, is out")
	ok(W.band(0.0) == 0 and W.band(reach * float(W.cfg.amber_from)) == 0 and W.band(reach * float(W.cfg.amber_from) + 1.0) == 1 and W.band(reach) == 1 and W.band(reach + 1.0) == 2, "the marking: blue, amber in the last part before the limit, red beyond")
	ok(W.say(reach + 60.0).contains("No plots here") and W.say(reach + 60.0).contains(str(roundi(reach + 60.0))) and W.say(reach + 60.0).contains(str(roundi(reach))), "the hover beyond the line says why, with both numbers: '%s'" % W.say(reach + 60.0))
	ok(W.say(INF).contains("no lane joins"), "a stretch no lane joins to a well says so: '%s'" % W.say(INF))
	ok(W.say(20.0).contains("In reach") and W.say(reach - 1.0).contains("only just"), "in reach and near the limit have their own words")
	var svs := [{"kind": "fountain", "at": Vector2.ZERO, "town": 0}, {"kind": "well", "at": Vector2(900, 0), "town": 1, "site": true}, {"kind": "store_house", "at": Vector2(500, 0), "town": 2}, {"kind": "second_well", "at": Vector2(300, 0), "town": 3}]
	var tw := W.towns_with_water(svs)
	ok(tw.has(0) and tw.has(3) and not tw.has(1) and not tw.has(2), "a town has water once a well or second well of its own is built (a well still being founded does not count yet)")
	var spots := [{"town": 0, "effort": 20.0}, {"town": 0, "effort": reach + 5.0}, {"town": 2, "effort": INF}, {"town": 3, "effort": INF}, {"town": 0, "effort": reach}]
	ok(W.beyond(spots, tw) == [1, 3], "plots beyond the reach go; a town with no well yet is not limited (%s)" % str(W.beyond(spots, tw)))
	# the measure itself: a lane up a hill from a well; houses every 10 m
	var hh = H.new()
	var houses := []
	for i in 30:
		houses.append({"id": str(i), "at": Vector2(5.0 + 10.0 * i, 2.0), "y": 0.06 * (5.0 + 10.0 * i), "home_floors": 1})
	var town := {"lanes": [lane(0, 300, 0.06)], "houses": houses, "services": [{"kind": "fountain", "at": Vector2(0, -2), "y": 0.0}]}
	var only: Dictionary = hh.house_efforts(town, ["water"])
	var all: Dictionary = H.new().house_efforts(town)
	ok(only.size() == 1 and only.has("water") and str(only.water) == str(all.water), "asked for water alone, the measure gives the same efforts as the water need gets")
	var last_in := -1
	var first_out := -1
	var rising := true
	for i in 30:
		var e := float(only.water[str(i)])
		if i > 0 and e < float(only.water[str(i - 1)]):
			rising = false
		if W.in_reach(e):
			last_in = i
		elif first_out < 0:
			first_out = i
	ok(rising and last_in >= 0 and first_out == last_in + 1 and first_out < 30, "up a lane that climbs 6 m in 100, houses are in reach up to %d m along and beyond the line from %d m (reach %.0f; the climb counts: on the flat it would be about %.0f m)" % [5 + 10 * last_in, 5 + 10 * first_out, reach, reach])
	var flat := {"lanes": [lane(0, 300, 0.0)], "houses": [], "services": [{"kind": "fountain", "at": Vector2(0, -2), "y": 0.0}]}
	for i in 30:
		(flat.houses as Array).append({"id": str(i), "at": Vector2(5.0 + 10.0 * i, 2.0), "y": 0.0, "home_floors": 1})
	var fe: Dictionary = H.new().house_efforts(flat, ["water"])
	var flat_in := 0
	for i in 30:
		if W.in_reach(float(fe.water[str(i)])):
			flat_in += 1
	ok(flat_in > last_in + 1, "on a level lane the line is further out (%d houses in reach against %d up the hill)" % [flat_in, last_in + 1])
	print("%d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
