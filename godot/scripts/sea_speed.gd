class_name SeaSpeed
extends RefCounted
## N34, N36 (27 Dec 2026): how long a boat needs for its way. Rules only: nothing here draws. Before, every trip was counted in whole days and the boat
## drawn along its course by the share of the day, so it went slower the longer the day became. Now it is the other way round: each kind of boat has a
## speed (data/sea_speeds.json), a trip takes its course's length by that speed, and what it brings is there when the boat is.
## Every time here is in seconds of the game's clock at 1x (Coin.clock), every length in metres.

## How much later than usual a boat may be there, so that no two meet on the way (a part of the day: about its `ashore` seconds; BoatWays).
## After "turns" it is on its way home, or waits for its hour.
const WAITS := 0.02

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/sea_speeds.json"))


## Metres a second of this kind of boat.
static func pace(boat: String) -> float:
	ready()
	return maxf(0.1, float(cfg.metres_a_second.get(boat, cfg.metres_a_second.gozzo)))


## The seconds a way of so many metres takes: at its speed, and a little for gathering way and slowing down.
static func seconds(boat: String, metres: float) -> float:
	return maxf(0.0, metres) / pace(boat) + float(cfg.gathers)


## Which part of such a time it gathers way, and again slows down (for FishTrips.gone).
static func gather(secs: float) -> float:
	ready()
	return clampf(float(cfg.gathers) / maxf(0.001, secs), 0.0, 0.5)


## A route boat's day over a way of so many metres, in parts of a day of `day_s` seconds; late = how much later than the first boat it casts off, which
## is not in the numbers. first: the part of the day before which it cannot sail (LH1: it has lain off the harbour and is only just in). {"out_from", "out_to", "back_from", "back_to", "gather", "ashore": from when its load is the other town's}
static func route_day(boat: String, metres: float, day_s: float, late := 0.0, first := 0.0) -> Dictionary:
	ready()
	var R: Dictionary = cfg.route
	var way := seconds(boat, metres) / day_s
	var from := maxf(float(R.leave), first)
	var home := float(R.home)
	var last := float(R.home_last) - late
	var short := 2.0 * way + float(R.lie) / day_s - (home - from)
	if short > 0.0:                                            # a long way: it leaves earlier, then it is home later
		var early := minf(short, from - maxf(float(R.leave_first), first))
		from -= early
		home = minf(home + short - early, maxf(home, last))
	var lie := home - from - 2.0 * way
	if lie < float(R.lie_least) / day_s:                      # longer still: faster than it would, so that it is home before the next dawn
		lie = float(R.lie_least) / day_s
		way = (home - from - lie) * 0.5
	return {"out_from": from, "out_to": from + way, "back_from": home - way, "back_to": home, "gather": gather(way * day_s), "ashore": from + way + float(R.ashore) / day_s, "turns": from + way + WAITS + 0.01}


## The hours of an outpost's boat, out in the morning and home in the evening ("sail" of data/outposts.json has when it leaves and when it is home).
static func camp_day(boat: String, metres: float, day_s: float, S: Dictionary) -> Dictionary:
	var way := seconds(boat, metres) / day_s
	var most := (float(S.home) - float(S.out)) * 0.45          # (never the whole day at sea; no camp is as far as that)
	way = minf(way, most)
	return {"out": [float(S.out), float(S.out) + way], "home": [float(S.home) - way, float(S.home)], "gather": gather(way * day_s)}


## UI1: the same moment as a clock shows it: [how many days on, "11:20"].
static func clock_at(now: float, secs: float) -> Array:
	Coin.ready()
	var at := (now + maxf(0.0, secs)) / float(Coin.cfg.rent.every_seconds)
	var m := roundi(Coin.hour(at - floorf(at)) * 6.0) * 10 % 1440
	return [int(floorf(at)), "%d:%02d" % [m / 60, m % 60]]


## When something is there that takes `secs` from now on, in plain words: "today, about 14:00". now = seconds since dawn.
static func there(now: float, secs: float) -> String:
	Coin.ready()
	var day_s := float(Coin.cfg.rent.every_seconds)
	var at := now + maxf(0.0, secs)
	var days := int(floorf(at / day_s))
	var part := at / day_s - days
	var m := roundi(Coin.hour(part) * 6.0) * 10 % 1440          # to ten minutes: nobody needs it finer
	var dark := part > float(Coin.cfg.day.night_from) + 0.001
	var when := "tonight" if dark else "today"
	if days == 1:
		when = "tomorrow night" if dark else "tomorrow"
	elif days > 1:
		when = "in %d days" % days
	return "%s, about %d:%02d" % [when, m / 60, m % 60]
