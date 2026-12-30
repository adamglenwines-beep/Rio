extends SceneTree
## HARB1 (30 Dec 2026): how long the masons take for a pier, a quay and a breakwall, by the rules alone (HarbourSite). Run from the repo root:
##   godot --headless --path godot -s tests/harbour_time_test.gd

var fails := 0
var checks := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func at(day: float) -> void:                                    # the game's clock stands at so many days
	Records.today = int(day)
	Coin.clock = (day - int(day)) * float(Coin.cfg.rent.every_seconds)


## A work of this kind whose stone and wood come `each` a day (all in good time if it is large): on which day is it finished? Begun on day 10 at `hour` (0 to 1).
func days(kind: String, more: Dictionary, price: Dictionary, begun: float, each := 1000) -> Array:
	HarbourSite.reset()
	at(10.0 + begun)
	var s := {"kind": kind, "at": Vector2(3, 4)}
	s.merge(more)
	s["site"] = HarbourSite.begin(price, HarbourSite.pace(kind, HarbourSite.metres(s)))
	var yard := {"stone": 0, "wood": 0}
	var half := -1.0
	var most := 0
	for i in 60 * 48:
		at(10.0 + begun + i / 48.0)
		if i % 48 == 0:                                          # once a day the carriers bring what it asks
			var a := HarbourSite.asks(s)
			for g in a:
				yard[g] += mini(int(a[g]), each)
				s.site.get_or_add("coming", {})[g] = yard[g]
		most = maxi(most, int(yard.stone))
		var n := HarbourSite.fetches(s, yard)
		if not n.is_empty():
			HarbourSite.lay_from(s.site, float(HarbourSite.laid(s)[0]))
			for g in n:
				yard[g] -= int(n[g])
				s.site.coming[g] = yard[g]
				s.site[g] += int(n[g])
		if half < 0.0 and HarbourSite.ready_share(s) >= 0.5:
			half = i / 48.0
			if kind == "breakwall":
				var c := HarbourSite.calms(s)
				ok(not c.is_empty() and absf(Breakwall.length(c.pts) / Breakwall.length(s.pts) - 0.5) < 0.06, "half a wall calms the water with its finished half")
		if HarbourSite.done(s.site) and float(HarbourSite.laid(s)[0]) >= 0.9999:
			return [i / 48.0, int(10.0 + begun + i / 48.0) - 10, half, most, s]
	return [INF, 999, half, most, s]


func _init() -> void:
	Coin.ready()
	Piers.ready()
	Breakwall.ready()
	Quay.ready()
	QuayLaying.ready()
	HarbourSite.ready()
	var wall := {"pts": [Vector2(0, 0), Vector2(60, 0), Vector2(60, 40)]}
	var quay := {"pts": [Vector2(0, 0), Vector2(40, 0)], "poly": [Vector2(0, 0), Vector2(40, 0), Vector2(40, 8), Vector2(0, 8)]}
	for begun: float in [0.05, 0.4, 0.8]:
		var p := days("pier", {"n": 5, "dir": Vector2(1, 0)}, {"wood": 14, "stone": 9}, begun)
		var q := days("quay", quay, Quay.cost(320.0), begun)
		var w := days("breakwall", wall, Breakwall.cost(100.0), begun)
		print("begun at %.2f of the day: a pier of %.1f m %.1f days (%d sunrises), a quay of 40 m %.1f (%d), a breakwall of 100 m %.1f (%d); half of the wall after %.1f; at most %d stone in its yard" % [begun, HarbourSite.metres(p[4]), p[0], p[1], q[0], q[1], w[0], w[1], w[2], w[3]])
		ok(p[1] == 1, "a short pier takes one sunrise")
		ok(q[1] == 4 or q[1] == 3 and begun < 0.1, "a quay of 40 m takes four")
		ok(absi(w[1] - 16) <= 1, "a breakwall of 100 m about sixteen")
		ok(w[2] > 7.0 and w[2] < 10.0, "half of it stands after about half the time")
		ok(int(w[3]) <= 36, "only two sunrises' stone waits in the yard (%d)" % w[3])
		ok(int(w[4].site.stone) == int(Breakwall.cost(100.0).stone), "and all its stone is in it")
	ok(int(Breakwall.cost(100.0).stone) == 252, "100 m of breakwall take three times the 84 stone of before")
	for k in [["pier", 16.8, 1], ["quay", 40.0, 4], ["breakwall", 100.0, 16]]:
		ok(HarbourSite.sunrises(k[0], k[1]) == k[2], "the tool says so: %s" % str(k))
	var slow := days("breakwall", wall, Breakwall.cost(100.0), 0.3, 8)
	ok(slow[1] >= 30, "with 8 stone a day it waits for its stone (%d sunrises)" % slow[1])
	# taken away half built: half of what is laid, all of what is not
	HarbourSite.reset()
	at(3.2)
	var s := {"kind": "breakwall", "at": Vector2.ZERO}
	s.merge(wall)
	s["site"] = HarbourSite.begin(Breakwall.cost(100.0), HarbourSite.pace("breakwall", 100.0))
	s.site.stone = 40
	var b := HarbourSite.back(s.site, 0.5)
	ok(int(b.stone) == 40, "nothing laid yet: all 40 come back (%s)" % str(b))
	at(5.2)
	var laid := float(HarbourSite.laid(s)[0])
	b = HarbourSite.back(s.site, 0.5)
	var in_ := ceili(252 * laid)
	ok(in_ > 20 and int(b.stone) == in_ / 2 + 40 - in_, "of what is laid (%d) half: %s" % [in_, str(b)])
	# a save and a load: the same numbers from the same words
	var s2: Dictionary = str_to_var(var_to_str(s))
	ok(HarbourSite.laid(s2) == HarbourSite.laid(s), "the same after a save and a load")
	print("Harbour time tests: %d checks, %d failed" % [checks, fails])
	quit(0 if fails == 0 else 1)
