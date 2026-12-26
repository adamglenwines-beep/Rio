class_name RopeToss
extends RefCounted
## T5 (28 Dec 2026): the rules of the rope that is tossed on to a bollard. Nothing here draws (scripts/toss_show.gd does). A fishing gozzo that comes home to a quay
## glides in slower than before and lies still a moment before its second, so that there is time for the toss; it is home at the very same second as ever.
## Everything follows from the time of day alone: after a load, a pause or a jump the same second gives the same picture. Numbers: data/toss.json.

static var cfg := {}
static var _way := PackedFloat32Array()    # metres still to go at each corner of cfg.run, without the first piece


## The loop's numbers: with the new bollards (Y6) those of the new stone.
static func loop() -> Dictionary:
	if not BoatRamp.on():
		return cfg.loop
	if _loop.is_empty():
		_loop = (cfg.loop as Dictionary).merged(cfg.new_stone, true)
	return _loop


static var _loop := {}


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/toss.json"))
	var R: Array = cfg.run
	_way.resize(R.size())
	for i in range(R.size() - 2, -1, -1):
		_way[i] = _way[i + 1] + (float(R[i][1]) + float(R[i + 1][1])) * 0.5 * (float(R[i + 1][0]) - float(R[i][0]))


static func on() -> bool:
	return StoneRun.on("toss")


## Seconds before it is home at which the boat stops being rowed.
static func begins() -> float:
	return float(cfg.clip.end) - float(cfg.run[0][0])


## How fast it is rowed home so that the slow end fits in: metres = its way home, leg = the seconds it has, gather = the share of them in which it gathers way
## (FishTrips.gone). 0: it cannot be done.
static func pace(metres: float, leg: float, gather: float) -> float:
	ready()
	var R: Array = cfg.run
	var half := (float(R[1][0]) - float(R[0][0])) * 0.5              # the first piece begins at the speed we look for
	var rest := _way[1] + float(R[1][1]) * half
	var time := leg - begins() - leg * gather * 0.5 + half
	if leg < begins() * 1.5 or metres < rest * 1.5 or time <= 0.0:
		return 0.0
	var v := (metres - rest) / time
	return v if v <= float(cfg.most) and v >= float(R[1][1]) else 0.0


## Metres it still has to go, `left` seconds before it is home. v: pace().
static func to_go(left: float, metres: float, leg: float, gather: float, v: float) -> float:
	var R: Array = cfg.run
	var c := float(cfg.clip.end) - left
	if c >= float(R[-1][0]):
		return 0.0
	if c < float(R[0][0]):
		var t := leg - left                                         # since it set off
		var g := maxf(0.0001, leg * gather)
		return metres - v * (t * t / (2.0 * g) if t < g else t - g * 0.5)
	var i := 0
	while c > float(R[i + 1][0]):
		i += 1
	var a := v if i == 0 else float(R[i][1])
	var long := float(R[i + 1][0]) - float(R[i][0])
	var on_ := float(R[i + 1][0]) - c                                # seconds to the next corner
	var b := float(R[i + 1][1])
	return _way[i + 1] + on_ * (b + (a - b) * on_ / long * 0.5)


## The moment of the day at which BoatRoutes.at() has it where it is to be now. S: its hours; day_s: seconds of a day; metres: its way home. ph itself when there is no toss.
static func slowed(ph: float, S: Dictionary, day_s: float, metres: float) -> float:
	var span := float(S.back_to) - float(S.back_from)
	if ph <= float(S.back_from) or ph >= float(S.back_to):
		return ph
	var gather := float(S.get("gather", 0.0))
	var v := pace(metres, span * day_s, gather)
	if v <= 0.0:
		return ph
	var r := to_go((float(S.back_to) - ph) * day_s, metres, span * day_s, gather, v)
	return minf(float(S.back_to) - 0.0000001, float(S.back_from) + (1.0 - ungone(r / metres, gather)) * span)


## FishTrips.gone the other way round: the share of the time after which this share of the way is behind it.
static func ungone(x: float, share: float) -> float:
	x = clampf(x, 0.0, 1.0)
	if share <= 0.0:                                                # (smoothstep's inverse)
		return 0.5 - sin(asin(1.0 - 2.0 * x) / 3.0)
	share = minf(share, 0.5)
	var full := 1.0 - share
	var bend := share / (2.0 * full)
	if x < bend:
		return sqrt(2.0 * share * full * x)
	if x > 1.0 - bend:
		return 1.0 - sqrt(2.0 * share * full * (1.0 - x))
	return x * full + share * 0.5


## Can he throw it there? stone: the bollard as seen from him at the moment he lets go (x = to his left, y = ahead).
static func in_reach(stone: Vector2) -> bool:
	ready()
	return stone.y > 0.5 and stone.length() <= float(cfg.reach.far) and absf(rad_to_deg(atan2(stone.x, stone.y))) <= float(cfg.reach.aside)


## Where the loop is, u = 0 (it leaves his hand) to 1 (it is over the stone): as high as anything goes that is in the air for that long.
static func flight(from: Vector3, to: Vector3, u: float) -> Vector3:
	var T := float(cfg.clip.lands) - float(cfg.clip.go)
	return from.lerp(to, u) + Vector3.UP * (9.81 * T * T * 0.5 * u * (1.0 - u))


## Metres still to go at a second of his movement (after the last pull at the oars).
static func way_left(c: float) -> float:
	ready()
	return to_go(float(cfg.clip.end) - c, 0.0, 0.0, 0.0, float(cfg.run[0][1]))


## How high over the paving the loop lies at rest: with the stone well to the boat's left or right a little higher or lower, for its neighbour's loop lies there too.
static func rests_at(aside: float) -> float:
	ready()
	return float(loop().rest_up) + float(loop().tier) * (0.0 if absf(aside) < 1.0 else signf(aside))


## A number that changes with the second of the movement: L = [[second, number], ..], softly from one to the next.
static func curve(L: Array, c: float) -> float:
	if c <= float(L[0][0]):
		return float(L[0][1])
	for i in range(1, L.size()):
		if c < float(L[i][0]):
			return lerpf(float(L[i - 1][1]), float(L[i][1]), smoothstep(float(L[i - 1][0]), float(L[i][0]), c))
	return float(L[-1][1])
