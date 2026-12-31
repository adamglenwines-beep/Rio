extends SceneTree
## RAIN1: when it rains (scripts/rain.gd, data/rain.json), without a picture.
## godot --headless --path godot --script tests/rain_test.gd
var n := 0
var bad := 0

func ok(yes: bool, what: String) -> void:
	n += 1
	if not yes:
		bad += 1
		print("  FAILED: ", what)


class Stand extends Node:
	var rain: Rain


func _initialize() -> void:
	# off: at first, on every level, and then there is nothing of it
	Quality.ready()
	Quality.chosen = {}
	ok(not Rain.on(), "off at first")
	for l in Quality.cfg.levels:
		Quality.set_level(l, false)
		ok(Quality.choice("rain") == "now" and not Quality.cfg.settings.rain.choices.now.do.on, "off on level " + l)
	Quality.chosen = {}
	var m := Stand.new()
	Rain.see(m, false)
	ok(m.rain == null and m.get_child_count() == 0, "off: no rain is made")
	StoneRun.set_on("rain_now", true)
	Rain.see(m, false)
	ok(m.rain != null and m.get_child_count() == 1, "Rain now: it is made")
	StoneRun.set_on("rain_now", false)
	Rain.see(m, false)
	ok(m.rain == null, "and goes again")
	m.free()
	# the same game and day: the same rain, whatever was asked in between (as after loading)
	var one := []
	for d in range(1, 200):
		one.append(Rain.spell(4711, d, "Autumn"))
	Rain.cfg = {}
	seed(99)
	var same := true
	var other := false
	for d in range(199, 0, -1):
		same = same and Rain.spell(4711, d, "Autumn") == one[d - 1]
		other = other or Rain.spell(4712, d, "Autumn") != one[d - 1]
	ok(same, "the same game and day: the same rain")
	ok(other, "another game: other rain")
	# how often, and that it lies within its day and comes and goes slowly
	var wet := {}
	for s in ["Spring", "Summer", "Autumn", "Winter"]:
		wet[s] = 0
		for d in range(1, 1001):
			var p := Rain.spell(5, d, s)
			wet[s] += 1 if p.y > 0.0 else 0
			if not (p.x >= 0.0 and p.y <= 24.0 and (p.y == 0.0 or p.y - p.x >= 3.9)):
				ok(false, "a spell lies within its day")
	ok(wet.Summer < 80 and wet.Autumn > 2 * wet.Spring and wet.Winter > 2 * wet.Spring - 60, "more in autumn and winter, hardly any in summer: %s" % wet)
	var was := 0.0
	var jump := 0.0
	var most := 0.0
	for i in 24 * 60 * 20:                                     # twenty days, minute by minute
		var now := Rain.at(5, 1 + i / 1440, fposmod(6.0 + i / 60.0, 24.0), "Autumn")
		jump = maxf(jump, absf(now - was))
		most = maxf(most, now)
		was = now
	ok(jump < 0.03 and most == 1.0, "it comes and goes slowly: %.3f a minute at most" % jump)
	# RAIN2: the ground: wet in the rain, slowly dry after it
	Rain._wet_ground(1.0)
	m = Stand.new()
	m.rain = Rain.new()
	Rain.see(m, false)
	ok(m.rain == null and Rain.ground == 0.0, "switched off: dry")
	m.free()
	var tried := 0
	for d in range(2, 400):
		var p := Rain.spell(5, d, Rain.season(d))
		if p.y == 0.0 or p.y > 18.0 or Rain.spell(5, d - 1, Rain.season(d - 1)).y > 0.0:
			continue
		tried += 1
		var w := []
		for h in [p.x - 0.01, p.x + 0.3, p.x + 1.0, p.y, p.y + 2.5, p.y + 5.1]:
			w.append(Rain.soaked(5, d, fposmod(6.0 + h, 24.0)) if h >= 0.0 else 0.0)
		ok(w[0] == 0.0 and w[1] > 0.0 and w[1] < 1.0 and w[2] == 1.0 and w[3] > 0.99 and w[4] > 0.2 and w[4] < 0.8 and w[5] == 0.0, "dry, wet, drying, dry: day %d %s" % [d, w])
		Rain.cfg = {}
		ok(Rain.soaked(5, d, fposmod(6.0 + p.y + 2.5, 24.0)) == w[4], "the same after loading")
	ok(tried > 5, "enough wet days tried: %d" % tried)
	jump = 0.0
	was = Rain.soaked(5, 1, 6.0)
	for i in 24 * 60 * 40:                                     # over dawn too: the last day's rain dries on
		var now := Rain.soaked(5, 1 + i / 1440, fposmod(6.0 + i / 60.0, 24.0))
		jump = maxf(jump, absf(now - was))
		was = now
	ok(jump < 0.06, "no jumps of the wet: %.3f a minute at most" % jump)
	print("Rain: %d checks, %d failed" % [n, bad])
	quit(0 if bad == 0 else 1)
