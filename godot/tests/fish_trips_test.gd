extends SceneTree
## H1 (second half): the hours of the fishing boats (scripts/fish_trips.gd) and a whole day with them, minute by minute, by the rules alone:
## nobody of a boat is ashore while it is at sea, none is at sea without its crew, each is home when its fish lands, none rows faster than
## the limit, and the day's catch is the same to the last fish as with the boats' old hours.
##   godot --headless --path . -s tests/fish_trips_test.gd

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		print("FAIL: ", what)


func _init() -> void:
	RealCarry.ready()
	RealCarry.on = true
	RealCarry.apply()
	Rowing.ready()
	Trades.ready()
	_way()
	var net := StoneRun.on("net")
	for on: bool in [false, true]:                             # H2: with the net a boat stays longer, for two throws; without it as before
		StoneRun.set_on("net", on)
		_hours(NetThrow.fish() if on else float(FishTrips.cfg().fish))
	StoneRun.set_on("net", net)
	_night()
	_day()
	_nth()
	print("%d checks, %d failed" % [checks, fails])
	quit(1 if fails else 0)


## DEMO-FISH (2 Jan 2027): a drawn house is called "zone:12:1", so a boat's place is "fish:zone:12:1:0". Its number in its house is the last part:
## read as the third part it was 12, and the boat came home 12 x 9 seconds early, with no time left to throw its net.
func _nth() -> void:
	var b := Node3D.new()
	for k in [["fish:zone:12:1:0", 0], ["fish:zone:3:7:1", 1], ["fish:h4:0", 0], ["fish:h4:2", 2]]:
		b.set_meta("place", k[0])
		ok(FishingDay._nth(b) == int(k[1]), "the boat %s is boat %d of its house (got %d)" % [k[0], k[1], FishingDay._nth(b)])
	b.free()


func _way() -> void:
	for share: float in [0.0, 0.05, 0.1, 0.3, 0.5]:
		var last := 0.0
		var good := true
		for i in 1001:
			var u := FishTrips.gone(i / 1000.0, share)
			good = good and u >= last - 0.0000001 and absf(u + FishTrips.gone(1.0 - i / 1000.0, share) - 1.0) < 0.0001
			last = u
		ok(good and last == 1.0 and FishTrips.gone(0.0, share) == 0.0, "it goes on and on, and slows down as it gathered way (share %.2f)" % share)
	var way := PackedVector2Array([Vector2.ZERO, Vector2(10, 0), Vector2(10, 30)])
	ok(absf(BoatRoutes.length(FishTrips.cut(way, 0.5)) - 20.0) < 0.001 and FishTrips.cut(way, 0.5)[2] == Vector2(10, 10), "half a course")


## One boat, for every landing hour of the morning and ways from 15 to 160 metres.
func _hours(longest: float) -> void:
	var T := FishTrips.cfg()
	var usual := 0
	var early := 0
	var hard := 0
	var short := 0
	for land in range(130, 260, 5):
		for metres: float in [15.0, 40.0, 55.0, 75.0, 110.0, 160.0]:
			for slides in [false, true]:
				for nth in 2:
					var D := FishTrips.day(land, metres, hash([land, metres]), nth, slides)
					var says := "landing at %d s, %.0f m, %s: %s" % [land, metres, "from the beach" if slides else "from a berth", str(D)]
					ok(not D.is_empty() and is_equal_approx(D.home, land - nth * float(T.apart)), "home when its fish lands, a second boat a little before; " + says)
					ok(D.leave >= 0.0 and D.leave <= D.there and D.there < D.start and D.start < D.home, "one thing after the other, and not before dawn; " + says)
					ok(D.pace <= float(T.most) + 0.001 and D.pace >= float(T.pace) - 0.001 and D.share <= 1.0 and D.share > 0.1, "never faster than looks natural; " + says)
					ok(absf((D.there - D.leave - D.slide) - (metres * D.share / D.pace + float(T.gather))) < 0.01, "the way at that pace; " + says)
					var fish: float = D.start - D.there
					ok(fish <= longest * (1.0 + float(T.fish_differ)) + 0.01 and fish >= minf(float(T.fish_least), (D.home - 2.0 * D.slide - float(T.dawn)) * float(T.fish_share)) - 0.01, ("fishes about %.0f s at most, 20 seconds at least (a little less if it must slide down a beach first); " % longest) + says)
					ok(D.share == 1.0 or D.pace == float(T.most), "it turns back early only when it cannot go faster; " + says)
					usual += 1 if fish >= longest * (1.0 - float(T.fish_differ)) - 0.01 else 0
					early += 1 if fish < longest * (1.0 - float(T.fish_differ)) - 0.01 else 0
					hard += 1 if D.pace > float(T.pace) + 0.001 else 0
					short += 1 if D.share < 1.0 else 0
	ok(usual > 100 and early > 50 and hard > 20 and short > 0, "all kinds of morning were tried: %d usual, %d that fish less, %d that pull harder, %d that do not go all the way" % [usual, early, hard, short])
	ok(FishTrips.day(12.0, 55.0, 1).is_empty(), "no time for a trip at all: it stays at home")
	var a := FishTrips.day(200.0, 55.0, 1)
	var b := FishTrips.day(200.0, 55.0, 2)
	ok(absf(a.leave - b.leave) > 0.2, "two boats that land together do not leave together")
	ok(absf(a.there - a.leave - 39.5) < 0.1, "the usual 55 m take %.1f s" % (a.there - a.leave))


func _night() -> void:
	var D := FishTrips.night(638.0, 748.0, 55.0)
	ok(D.leave == 638.0 and D.home == 748.0 and D.pace == float(FishTrips.cfg().pace) and D.start > D.there, "an anchovy boat keeps its hours and rows at the same pace")
	var E := FishTrips.night(638.0, 736.0, 90.0, true)
	ok(E.leave >= 638.0 and is_equal_approx(E.home, 736.0) and E.pace <= float(FishTrips.cfg().most) + 0.001, "a long way in a short night: %s" % str(E))
	ok(FishTrips.out_then(638.0, 736.0, 10.0, 20.0, 720.0) and not FishTrips.out_then(638.0, 736.0, 17.0, 60.0, 720.0) and FishTrips.out_then(638.0, 736.0, 600.0, 640.0, 720.0), "it is out over midnight and dawn")


## Seven houses. f0 has fish left from yesterday, carried ashore at dawn; f5's boat lies on the beach; f6 fishes anchovies by night.
func _plan() -> Dictionary:
	var out := []
	for i in 6:
		var hid := "%d.5,-%d.0" % [80 + i * 7, 40 + i * 3]
		out.append({"house": hid, "at": Vector2(i * 5, 0), "n": 5 + i, "own": [hid + "/0"], "to": "store:1", "eff": 40.0 + 25.0 * i, "hour": LiveFish.landing_hour(hid), "row": 0.75 if i == 2 else 0.0, "mules": 1 if i == 3 else 0})
	out.append({"house": "200.0,10.0#anchovies", "at": Vector2(40, 0), "n": 6, "own": [], "to": "store:1", "eff": 60.0, "hour": 6.7, "row": 0.0, "good": "anchovies", "park": "house"})
	return {"landings": out, "links": [{"from": "store:1", "to": "stall:2", "eff": 80.0, "cart": false, "goods": ["fish", "anchovies"]}], "shoppers": [{"fam": "x/0", "stall": "stall:2", "eff": 50.0}],
		"carriers": {"mule": 0, "cart": 0, "porter": 2}, "places": ["store:1", "stall:2"]}


func _day() -> void:
	var T := FishTrips.cfg()
	var day_s := float(Coin.cfg.rent.every_seconds)
	var S0: Dictionary = Trades.cfg.boats.sail
	var towns := []
	for with in [true, false]:                                # the same three days with the boats looked at, and without
		var L := LiveFish.blank(0)
		var faults := []
		var most := 0.0
		var lands_off := 0.0
		var seen_ashore := {}
		var by_others := 0
		for d in 3:
			LiveFish.new_day(L, d + 1, _plan())
			if d == 1:
				LiveFish._put(L, "land:" + str(L.plan.landings[0].house), [[4, 1]])   # left from yesterday
				L["changed"] = true
			var boats := []
			for i in L.plan.landings.size():
				var P: Dictionary = L.plan.landings[i]
				var lands := NewTime.real_at(float(P.hour) + float(P.row))
				var D := FishTrips.night(637.0, minf(738.0, day_s + lands), 55.0) if i == 6 else FishTrips.day(lands, 45.0 + 12.0 * i, hash(P.house), 0, i == 5)
				boats.append({"P": P, "D": D, "S": FishTrips.sail(D, day_s, S0), "home": Vector2(0, i * 100.0), "spot": Vector2(D.share * (45.0 + 12.0 * i) if i < 6 else 55.0, i * 100.0), "was": Vector2.INF, "lands": lands, "landed": false})
			var t := 0.0
			var step := 0.25
			while t < day_s:
				LiveFish.advance(L, NewTime.hour_at(maxf(0.0, t - step)))   # (in the game the rules move on a frame after the clock)
				if with:
					for b in boats:
						var out: bool = t >= b.D.leave - 0.001 and t < b.D.home or t + day_s > b.D.leave and t + day_s < b.D.home
						var tt: float = t + day_s if t + day_s < float(b.D.home) + 1.0 else t
						var ph: float = tt / day_s
						var afloat := true
						var hauled := false
						if float(b.D.slide) > 0.0:
							var rp := BoatRoutes.ramp(ph, b.S)
							afloat = float(rp.u) >= 1.0
							hauled = float(rp.u) <= 0.0
							ph = float(rp.phase)
						var w := BoatRoutes.at(ph, b.home, 0.0, b.spot, b.S, t) if afloat else {"at": b.home, "state": "moored"}
						var aboard: bool = str(w.state) != "moored"          # (as plot_field.gd tells the crew)
						var away: bool = (w.at as Vector2).distance_to(b.home) > 0.01
						if away and not aboard or aboard and not out:
							faults.append("%.1f: %s away %s, aboard %s" % [t, b.P.house, away, aboard])
						if b.was != Vector2.INF:
							most = maxf(most, (w.at as Vector2).distance_to(b.was) / step)
						b.was = w.at
						if not b.landed and bool(b.P.landed if b.P.has("landed") else false):
							b.landed = true
							lands_off = maxf(lands_off, absf(t - (b.D.home if b.D.home < day_s else b.lands)))
							if aboard or away or not (afloat or hauled):
								faults.append("%.1f: %s lands its fish and is not home" % [t, b.P.house])
						for ld in L.loads + L.get("returns", []):
							var c := str(ld.carrier)
							if c.get_slice(":", 1) != str(b.P.house) or not c.left(1) in ["p", "c"] or c.begins_with("p2") or c.begins_with("mule"):
								continue
							var a := NewTime.real_at(float(ld.left))
							var z := NewTime.real_at(float(ld.arrive))
							var back: bool = not ld.has("id")
							if back and z <= t:                              # (home: live_view.gd draws it no more)
								continue
							if FishTrips.out_then(b.D.leave, b.D.home, 2.0 * a - z if back else a, z if back else 2.0 * z - a, day_s):
								by_others += 1                                 # drawn as another of the family
								continue
							seen_ashore["%s %s" % [b.P.house, c]] = true
							if aboard or out:
								faults.append("%.1f: %s of %s is ashore while the boat is out (%.1f to %.1f; %s of %.1f to %.1f)" % [t, c, b.P.house, b.D.leave, b.D.home, "back" if back else "out", a, z])
				t += step
		towns.append(L)
		if with:
			ok(faults.is_empty(), "nobody in two places, nobody missing: %d faults, %s" % [faults.size(), str(faults.slice(0, 4))])
			ok(lands_off <= 0.6, "each is home when its fish lands, to %.2f s" % lands_off)
			ok(most <= float(T.most) * 1.01, "the fastest %.2f metres a second" % most)
			ok(seen_ashore.size() >= 10 and by_others > 0, "man and child are seen carrying: %d of them; fish left from the day before is carried by the others of the house while the boat is out (%d looks)" % [seen_ashore.size(), by_others])
			var hours: Array = L.plan.landings.slice(0, 6).map(func(P): return snappedf(float(P.hour), 0.01))
			ok(hours.min() >= 9.0 and hours.max() <= 10.5, "the hours of the rules: %s" % str(hours))
	ok(str(towns[0].count) == str(towns[1].count) and int(towns[0].count.caught) > 100, "the same catch to the last fish: %s" % str(towns[0].count))
	# the number over a boat goes up between these hours
	var P0: Dictionary = {"house": "a", "n": 6, "own": ["a/0"]}
	var H := {"from": 7.2, "to": 8.5, "home": 9.4}
	ok(LiveFish.aboard(P0, 7.2, H) == 0 and LiveFish.aboard(P0, 7.9, H) in [2, 3, 4] and LiveFish.aboard(P0, 8.5, H) == 6 and LiveFish.aboard(P0, 9.3, H) == 6, "the catch aboard goes up while this boat fishes, and is what will be carried (N4: 6, not the family's own one)")
	ok(LiveFish.aboard(P0, 9.0, H, 5) == 5, "a boat's own part of its house's catch")
