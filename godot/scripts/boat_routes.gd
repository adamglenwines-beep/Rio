class_name BoatRoutes
## Where a fishing boat is at each part of the day (C1). Rules only: nothing here draws.
## The numbers are in data/trades.json -> boats.sail. A day is one rent day (coin.json);
## `phase` runs from 0 (dawn) to 1 (dusk). A boat lies at its mooring, sails to its fishing
## spot in the morning, drifts there, and sails home in the afternoon.


## A fishing spot for a boat moored at `home`, with `out` pointing out to sea. `deep` is a
## Callable(Vector2) -> bool: true where the water is deep enough. The straight line from the
## mooring to the spot must be deep all the way, so the route keeps to water and off the shore.
## `pick` varies which way each boat goes. Returns {"ok", "spot"}.
static func plan(home: Vector2, out: Vector2, deep: Callable, S: Dictionary, pick := 0) -> Dictionary:
	var fan: Array = S.fan
	for share in S.distance_shares:
		for i in fan.size():
			var ang := deg_to_rad(float(fan[(i + pick) % fan.size()]))
			var spot: Vector2 = home + out.normalized().rotated(ang) * float(S.distance) * float(share) * (1.0 - float(S.spread) * (pick % 3))
			if clear(home, spot, deep, float(S.step)):
				return {"ok": true, "spot": spot}
	return {"ok": false, "spot": home}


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
static func at(phase: float, home: Vector2, home_yaw: float, spot: Vector2, S: Dictionary, seconds := 0.0) -> Dictionary:
	var st := state(phase, S)
	var leg: Vector2 = spot - home
	var out_yaw := atan2(leg.x, leg.y)
	match st:
		"out":
			var t := (phase - float(S.out_from)) / maxf(0.001, float(S.out_to) - float(S.out_from))
			return {"at": home.lerp(spot, smoothstep(0.0, 1.0, t)), "yaw": lerp_angle(home_yaw, out_yaw, clampf(t * 5.0, 0.0, 1.0)), "state": st}
		"fishing":
			var a := seconds * float(S.drift_turn)
			return {"at": spot + Vector2(cos(a), sin(a)) * float(S.drift), "yaw": out_yaw + a, "state": st}
		"back":
			var t2 := (phase - float(S.back_from)) / maxf(0.001, float(S.back_to) - float(S.back_from))
			return {"at": spot.lerp(home, smoothstep(0.0, 1.0, t2)), "yaw": lerp_angle(out_yaw + PI, home_yaw, clampf((t2 - 0.8) * 5.0, 0.0, 1.0)), "state": st}
	return {"at": home, "yaw": home_yaw, "state": st}
