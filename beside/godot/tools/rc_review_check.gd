extends SceneTree
## Real carrying: the faults an independent review found, played again (22 Dec 2026).
## godot --headless --path godot --script tools/rc_review_check.gd
var ok := true
func _say(what: String, good: bool, more := "") -> void:
	ok = ok and good
	print("REVIEW %s: %s %s" % ["PASS" if good else "FAIL", what, more])


func _town(mules: int, n: int) -> Dictionary:
	var T := LiveFish.blank(1)
	T.places["store:0"] = [[n, 1]]
	var P := {"landings": [], "shoppers": [], "places": ["store:0", "stall:1"], "fallback": {}, "carriers": {"mule": 0, "cart": 0, "porter": 2},
		"links": [{"from": "store:0", "to": "stall:1", "eff": 100.0, "cart": false, "goods": ["fish"], "mules": mules}]}
	LiveFish.new_day(T, 2, P)
	return T


func _init() -> void:
	RealCarry.ready()
	RealCarry.on = true
	RealCarry.apply()
	var T := _town(0, 12)
	LiveFish.advance(T, 6.001)
	_say("two free porters leave together at dawn", T.loads.size() == 2, str(T.loads.map(func(l): return "%s %d at %.2f" % [l.carrier, l.n, l.left])))
	T = _town(2, 30)
	LiveFish.advance(T, 6.001)
	_say("two mules on the leg leave together, 12 each", T.loads.size() == 2 and int(T.loads[0].n) == 12 and int(T.loads[1].n) == 12)
	RealCarry.night_looks_only = true
	T = _town(0, 12)
	LiveFish.advance(T, 6.0)
	_say("night looks only: nothing sets out before the day begins", T.loads.all(func(l): return float(l.left) >= 6.0) and LiveFish.held(T, "stall:1") == 0)
	T = _town(0, 12)
	LiveFish.advance(T, 23.0)
	_say("night looks only: the store house is emptied round the clock", LiveFish.held(T, "store:0") == 0)
	RealCarry.night_looks_only = false
	for h in [6.5, 10.0, 13.0, 17.9, 22.0, 3.0]:
		RealCarry.turn(true)
		Coin.clock = fposmod(NewTime.real_at(h if h >= 6.0 else h + 24.0), 720.0)
		RealCarry.turn(false)
		var off_h := fposmod(NewTime.hour_at(Coin.clock), 24.0)
		var off_ok: bool = Coin.clock < 210.0 and (absf(off_h - h) < 0.1 or h < 7.0)
		RealCarry.turn(true)
		var on_h := fposmod(NewTime.hour_at(Coin.clock), 24.0)
		_say("the switch off and on again at %.1f keeps the hour" % h, off_ok and (absf(on_h - h) < 0.1 or h < 7.0), "(off %.2f, on %.2f)" % [off_h, on_h])
	print("REVIEW RESULT: %s" % ("PASS" if ok else "FAIL"))
	quit()
