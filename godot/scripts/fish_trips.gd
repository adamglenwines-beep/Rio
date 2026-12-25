class_name FishTrips
extends RefCounted
## H1 (second half): the hours of one fishing boat's trip. Rules only: nothing here draws, and nothing here changes a catch or when it
## lands. It is told the second at which the boat's own fish lands and works backwards: home at that very second, on its way home so long
## before, fishing about a minute before that, and out so long before that. The town's side is scripts/fishing_day.gd. Numbers: data/gozzo.json "trip".
## Every time is in seconds of the day at the normal speed, counted from dawn (Coin.clock); metres along its course.


static func cfg() -> Dictionary:
	Rowing.ready()
	return Rowing.cfg.trip


## How long the boat needs for so many metres: it gathers way, keeps to `pace` metres a second, and slows down again.
static func rows_for(metres: float, pace := 0.0) -> float:
	var T := cfg()
	return metres / maxf(0.05, pace if pace > 0.0 else float(T.pace)) + float(T.gather)


## How much of its way is behind the boat at `t` (0 to 1) of the time it takes. share: how much of that time it gathers way, and again how
## much it slows down (0 = the gentle curve of the older boats, slow at both ends and fast in the middle).
static func gone(t: float, share: float) -> float:
	t = clampf(t, 0.0, 1.0)
	if share <= 0.0:
		return smoothstep(0.0, 1.0, t)
	share = minf(share, 0.5)
	var full := 1.0 - share                                   # the way at full speed for the whole time, less half of it at each end
	if t < share:
		return t * t / (2.0 * share * full)
	if t > 1.0 - share:
		return 1.0 - (1.0 - t) * (1.0 - t) / (2.0 * share * full)
	return (t - share * 0.5) / full


## A day boat's trip: {"leave", "there", "start", "home", "slide", "share" (how much of its way it goes: 1 = all), "pace", "gather"}.
## lands: the second its fish lands. metres: its way out. who: whose boat, as a number (it picks how long it fishes and when it sets out if
## it must leave at dawn). nth: the how manieth boat of its house (each is home a little before the one after which the fish is landed).
## slides: it goes down a ramp or a beach first, and is hauled up last. {} = there is no time for a trip.
static func day(lands: float, metres: float, who: int, nth := 0, slides := false, haul := 0.0) -> Dictionary:
	var T := cfg()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([who, "trip"])
	var fish := (NetThrow.fish() if NetThrow.on() else float(T.fish)) * (1.0 + float(T.fish_differ) * (2.0 * rng.randf() - 1.0))
	var first := float(T.dawn) * rng.randf()                  # nobody leaves before this
	var home := lands - float(T.apart) * nth
	var slide := minf(float(T.slide), (home - first) * float(T.slide_share)) if slides else 0.0   # (the short days of before Real carrying)
	if haul > 0.0 and slides:                                  # P2: they pull it up and push it down, and need so many seconds for it, each way
		slide = minf(haul, (home - first) * float(T.haul_share))
	var pace := float(T.pace)
	var row := rows_for(metres)
	var share := 1.0
	var have := home - first - 2.0 * slide                     # all there is for rowing and fishing
	if have < 2.0 * row + fish:                                # an early landing: it leaves at dawn and fishes less
		var least := minf(float(T.fish_least), have * float(T.fish_share))
		fish = maxf(least, have - 2.0 * row)
		if have < 2.0 * row + fish:                              # still too short: he pulls harder, up to what looks natural
			row = (have - fish) * 0.5
			var g := float(T.gather)
			if row < 2.0 * g:
				return {}
			pace = metres / (row - g)
			if pace > float(T.most):                             # and then it does not go all the way out
				pace = float(T.most)
				share = pace * (row - g) / metres
	var start := home - slide - row
	return {"leave": start - fish - row - slide, "there": start - fish, "start": start, "home": home, "slide": slide, "share": share, "pace": pace,
		"gather": float(T.gather) / row}


## A boat that leaves at an hour of its own (the anchovy boats): out at `leave`, home at `home`, the way at the same pace; it fishes for what is left.
static func night(leave: float, home: float, metres: float, slides := false, haul := 0.0) -> Dictionary:
	var T := cfg()
	var slide := (haul if haul > 0.0 else float(T.slide)) if slides else 0.0
	var row := rows_for(metres)
	if home - leave > 2.0 * (row + slide) + float(T.fish_least):
		return {"leave": leave, "there": leave + slide + row, "start": home - slide - row, "home": home, "slide": slide, "share": 1.0, "pace": float(T.pace),
			"gather": float(T.gather) / row}
	var D := day(home - leave, metres, 0, 0, slides, haul)             # (a night too short for its way: as a boat that leaves at dawn)
	for k in ["leave", "there", "start", "home"]:
		if D.has(k):
			D[k] = float(D[k]) + leave
	return D


## Those hours as BoatRoutes reads them: parts of a day of `day_s` seconds. `base` = trades.json boats.sail.
static func sail(D: Dictionary, day_s: float, base: Dictionary) -> Dictionary:
	var S := base.duplicate()
	S.out_from = float(D.leave) / day_s
	S.out_to = float(D.there) / day_s
	S.back_from = float(D.start) / day_s
	S.back_to = float(D.home) / day_s
	S["gather"] = float(D.gather)
	S["drift"] = float(cfg().drift)
	S["turn"] = float(cfg().turn) / day_s
	S["ramp_share"] = float(D.slide) / maxf(0.001, float(D.there) - float(D.leave))
	return S


## The first `share` of a course.
static func cut(way: PackedVector2Array, share: float) -> PackedVector2Array:
	if share >= 0.999 or way.size() < 2:
		return way
	var left := BoatRoutes.length(way) * share
	var out := PackedVector2Array([way[0]])
	for i in way.size() - 1:
		var seg := way[i].distance_to(way[i + 1])
		if seg >= left:
			out.append(way[i].lerp(way[i + 1], left / maxf(0.001, seg)))
			return out
		left -= seg
		out.append(way[i + 1])
	return out


## Is somebody who walks from `a` to `b` ashore while the boat is out? Hours past midnight and yesterday's count too.
static func out_then(leave: float, home: float, a: float, b: float, day_s: float) -> bool:
	for k in [-1.0, 0.0, 1.0]:
		if a < home + k * day_s - 0.01 and b > leave + k * day_s - 2.0:   # (two seconds to climb in)
			return true
	return false
