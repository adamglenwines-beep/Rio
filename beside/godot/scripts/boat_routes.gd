class_name BoatRoutes
## Where a fishing boat is at each part of the day (C1). Rules only: nothing here draws.
## The numbers are in data/trades.json -> boats.sail. A day is one rent day (coin.json);
## `phase` runs from 0 (dawn) to 1 (dusk). A boat lies at its mooring, sails to its fishing
## spot in the morning, drifts there, and sails home in the afternoon.


## A fishing spot for a boat moored at `home`, with `out` pointing out to sea. `deep` is a
## Callable(Vector2) -> bool: true where the water is deep enough. The straight line from the
## mooring to the spot must be deep all the way, so the route keeps to water and off the shore.
## `pick` varies which way each boat goes. Returns {"ok", "spot"}.
static func plan(home: Vector2, out: Vector2, deep: Callable, S: Dictionary, pick := 0, route := Callable()) -> Dictionary:
	return plan_slowly.call(home, out, deep, S, pick, route, Callable())     # (nothing to wait for: found at once)


## V3 (25 Dec 2026): the same, a try at a time. `breathe` waits for the next picture when this one's time is up, and says true when the work is not
## wanted any more ({} then). `ahead` (from, to, breathe) finds a course out a little at a time before `route` is asked for it.
static func plan_slowly(home: Vector2, out: Vector2, deep: Callable, S: Dictionary, pick: int, route: Callable, breathe: Callable, ahead := Callable()) -> Dictionary:
	var fan: Array = S.fan
	for share in S.distance_shares:
		for i in fan.size():
			if breathe.is_valid() and await breathe.call():
				return {}
			var ang := deg_to_rad(float(fan[(i + pick) % fan.size()]))
			var spot: Vector2 = home + out.normalized().rotated(ang) * float(S.distance) * float(share) * (1.0 - float(S.spread) * (pick % 3))
			if clear(home, spot, deep, minf(float(S.step), 1.0)):   # L3: every metre, so a thin deck is never jumped over
				return {"ok": true, "spot": spot}
	if route.is_valid():                                      # L4: no straight course is clear: go round (a breakwall, a pier)
		for share in S.distance_shares:
			for i in fan.size():
				var ang := deg_to_rad(float(fan[(i + pick) % fan.size()]))
				var spot: Vector2 = home + out.normalized().rotated(ang) * float(S.distance) * float(share)
				if not bool(deep.call(spot)):
					continue
				if breathe.is_valid() and (await breathe.call() or not await ahead.call(home, spot, breathe)):
					return {}
				var w: PackedVector2Array = route.call(home, spot)
				if w.size() >= 2:
					w[0] = home
					w[w.size() - 1] = spot
					var all_clear := true                        # every metre of it in clear water, so no corner of a deck is clipped
					for j in w.size() - 1:
						all_clear = all_clear and clear(w[j], w[j + 1], deep, 1.0)
					if all_clear:
						return {"ok": true, "spot": spot, "way": w}
	return {"ok": false, "spot": home}


## L4: a point `u` (0 to 1) of the way along a course with bends, and the way it heads there.
static func along(way: PackedVector2Array, u: float) -> Dictionary:
	var total := 0.0
	for k in way.size() - 1:
		total += way[k].distance_to(way[k + 1])
	var goal := clampf(u, 0.0, 1.0) * total
	var run := 0.0
	for k in way.size() - 1:
		var seg := way[k].distance_to(way[k + 1])
		if run + seg >= goal and seg > 0.0001:
			var d := way[k + 1] - way[k]
			return {"at": way[k].lerp(way[k + 1], (goal - run) / seg), "yaw": atan2(d.x, d.y)}
		run += seg
	var e := way[way.size() - 1] - way[maxi(0, way.size() - 2)]
	return {"at": way[way.size() - 1], "yaw": atan2(e.x, e.y)}


## How long a course is, in metres.
static func length(way: PackedVector2Array) -> float:
	var total := 0.0
	for k in way.size() - 1:
		total += way[k].distance_to(way[k + 1])
	return total


## True if every point from a to b, `step` metres apart, is deep water.
static func clear(a: Vector2, b: Vector2, deep: Callable, step: float) -> bool:
	var n := maxi(1, int(ceil(a.distance_to(b) / maxf(0.1, step))))
	for i in range(1, n + 1):
		if not bool(deep.call(a.lerp(b, float(i) / n))):
			return false
	return true


## What the boat is doing at this part of the day: "moored", "out", "fishing" or "back".
static func state(phase: float, S: Dictionary) -> String:
	if phase < float(S.out_from) or phase >= float(S.back_to):
		return "moored"
	if phase < float(S.out_to):
		return "out"
	if phase < float(S.back_from):
		return "fishing"
	return "back"


## Where the boat is and which way it points: {"at": Vector2, "yaw": radians, "state"}.
## `home_yaw` is how it lies at its mooring; `seconds` only makes it drift while fishing.
static func at(phase: float, home: Vector2, home_yaw: float, spot: Vector2, S: Dictionary, seconds := 0.0, way := PackedVector2Array(), first := 0.0) -> Dictionary:
	var st := state(phase, S)
	var leg: Vector2 = spot - home
	var out_yaw := atan2(leg.x, leg.y)
	if way.size() > 2 and (st == "out" or st == "back"):     # L4: round a breakwall or pier, along the bends
		var t0 := (phase - float(S.out_from)) / maxf(0.001, float(S.out_to) - float(S.out_from)) if st == "out" \
			else 1.0 - (phase - float(S.back_from)) / maxf(0.001, float(S.back_to) - float(S.back_from))
		var u0 := FishTrips.gone(t0, float(S.get("gather", 0.0)))   # H1: how much of its way is behind it
		return {"at": along(way, u0).at, "yaw": points(way, u0, st == "back", home_yaw, first, float(S.get("rounds", 0.0))), "state": st, "u": u0}
	match st:
		"out":
			var t := (phase - float(S.out_from)) / maxf(0.001, float(S.out_to) - float(S.out_from))
			return {"at": home.lerp(spot, FishTrips.gone(t, float(S.get("gather", 0.0)))), "yaw": lerp_angle(home_yaw, out_yaw, clampf(t * 5.0, 0.0, 1.0)), "state": st}
		"fishing":
			var a := seconds * float(S.drift_turn)
			if S.has("gather"):                                 # H1: from the way it came, a little drifting, and round to the way home: no jumps
				var came: float = along(way, 1.0).yaw if way.size() > 2 else out_yaw
				var span := maxf(0.00001, float(S.back_from) - float(S.out_to))
				var turn := clampf(float(S.turn), 0.00001, span * 0.4)
				var loose := smoothstep(0.0, 1.0, (phase - float(S.out_to)) / turn) * smoothstep(0.0, 1.0, (float(S.back_from) - phase) / turn)
				var round_ := smoothstep(0.0, 1.0, 1.0 - (float(S.back_from) - phase) / turn)
				return {"at": spot + Vector2(cos(a), sin(a)) * float(S.drift) * loose, "yaw": came + sin(a) * 0.15 * loose + PI * round_, "state": st, "turning": round_ > 0.0}
			return {"at": spot + Vector2(cos(a), sin(a)) * float(S.drift), "yaw": out_yaw + a, "state": st}
		"back":
			var t2 := (phase - float(S.back_from)) / maxf(0.001, float(S.back_to) - float(S.back_from))
			return {"at": spot.lerp(home, FishTrips.gone(t2, float(S.get("gather", 0.0)))), "yaw": lerp_angle(out_yaw + PI, home_yaw, clampf((t2 - 0.8) * 5.0, 0.0, 1.0)), "state": st}
	return {"at": home, "yaw": home_yaw, "state": st}


## Which way a boat points at `u` (0 to 1) of a course with bends; back: it comes home on it. first: metres it goes before it turns out of its berth; rounds: as in trades.json.
static func points(way: PackedVector2Array, u: float, back: bool, home_yaw: float, first: float, rounds: float) -> float:
	var long := length(way)
	var turn := PI if back else 0.0
	var yaw := float(along(way, u).yaw)
	var near := rounds / maxf(0.1, long)                      # P2 (26 Dec 2026): it rounds a bend in its course, instead of spinning on it: it looks along the piece of its way just behind and before it
	var ahead: Vector2 = along(way, u + near).at - along(way, u - near).at
	if ahead.length() > 0.5:
		yaw = atan2(ahead.x, ahead.y)
	yaw += turn
	var turned := smoothstep(first, first + 9.0, u * long)
	if turned > 0.0 and turned < 1.0:                         # P2: where the course leads straight away from how it lies, always round by the same side
		var then: float = along(way, minf(1.0, (first + 9.0) / maxf(0.1, long))).yaw + turn
		return home_yaw + (angle_difference(home_yaw, then) + angle_difference(then, yaw)) * turned
	if first > 0.0:                                            # M1: it backs off its berth (or is warped out sideways) and only then turns
		return lerp_angle(home_yaw, yaw, turned)
	return lerp_angle(home_yaw, yaw, smoothstep(0.0, 9.0, u * long))   # E3: off a beach or a ramp it turns as it goes, too


## R9 (v1.181): a boat whose home is a boat ramp. The first `ramp_share` of its morning leg it slides down the
## ramp, and the last of its afternoon leg it is hauled back up; the sailing between is squeezed to fit.
## Returns {"u": 0 at rest on the ramp .. 1 afloat off its foot, "phase": the part of the day to hand to at()}.
static func ramp(phase: float, S: Dictionary) -> Dictionary:
	var share := clampf(float(S.get("ramp_share", 0.25)), 0.01, 0.9)
	var o0 := float(S.out_from)
	var o1 := float(S.out_to)
	var b0 := float(S.back_from)
	var b1 := float(S.back_to)
	var slide := share * (o1 - o0)
	var haul := clampf(float(S.get("up_share", share)), 0.01, 0.9) * (b1 - b0)   # (Y2: hauling it up takes its own time)
	if phase < o0 or phase >= b1:
		return {"u": 0.0, "phase": 0.0}
	if phase < o0 + slide:
		return {"u": (phase - o0) / slide, "phase": o0}
	if phase < o1:
		return {"u": 1.0, "phase": o0 + (phase - o0 - slide) / (o1 - o0 - slide) * (o1 - o0)}
	if phase < b0:
		return {"u": 1.0, "phase": phase}
	if phase < b1 - haul:
		return {"u": 1.0, "phase": b0 + (phase - b0) / (b1 - b0 - haul) * (b1 - b0)}
	return {"u": 1.0 - (phase - (b1 - haul)) / haul, "phase": b1 - 0.00001}


## R9: how a boat lies on a ramp at slide `u` (0 = at rest, 1 = afloat). R = {"rest": metres down the ramp from its
## top where it rests, "launch": metres out where it floats free, "deck": the ramp top above the water,
## "slope_deg", "keel": how far the boat's own middle sits above the ramp's stone (skids and hull)}.
## Returns {"d": metres out from the ramp's top, "y": height of the boat's waterline above the sea, "pitch":
## radians bow down, "dry": 1 on the stone (the sea does not move it) .. 0 afloat}.
static func ramp_pose(u: float, R: Dictionary) -> Dictionary:
	var slope := deg_to_rad(float(R.slope_deg))
	var d := lerpf(float(R.rest), float(R.launch), smoothstep(0.0, 1.0, clampf(u, 0.0, 1.0)))
	var on_stone := float(R.deck) - d * tan(slope) + float(R.keel) * cos(slope)     # where the ramp would hold it
	var level_over := maxf(0.05, float(R.get("level_over", 1.0)))                    # it comes level as it settles this last metre
	return {"d": d, "y": maxf(0.0, on_stone), "pitch": slope * clampf(on_stone / level_over, 0.0, 1.0), "dry": clampf(on_stone / 0.3, 0.0, 1.0)}
