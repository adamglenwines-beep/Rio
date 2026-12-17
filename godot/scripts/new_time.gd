class_name NewTime
extends RefCounted
## The new way time works (roofs and shadows run, T section; data/time.json). Rules only. Behind one switch:
## off = the game exactly as before T1.
## The clock (coin.json day): the working day runs from dawn_hour to dusk_hour over the first night_from of the
## 210 s day; the night passes quickly. Here "real seconds" are seconds at normal game speed.

static var cfg := {}
static var on := false
static var _set := false


static func ready() -> void:
	if _set:
		return
	_set = true
	var f := FileAccess.open("res://data/time.json", FileAccess.READ)
	if f:
		cfg = JSON.parse_string(f.get_as_text())
	if cfg == null:
		cfg = {}
	on = bool(cfg.get("on", false))
	var ua := OS.get_cmdline_user_args()
	if "--newtime" in ua:
		on = true
	if "--nonewtime" in ua:
		on = false


static func _day() -> Dictionary:
	Coin.ready()
	var D: Dictionary = Coin.cfg.day
	var total := float(Coin.cfg.rent.every_seconds)
	var work_h := float(D.dusk_hour) - float(D.dawn_hour)
	var work_s := total * float(D.night_from)
	return {"dawn": float(D.dawn_hour), "work_h": work_h, "work_s": work_s, "night_h": 24.0 - work_h, "night_s": total - work_s, "total": total}


## Real seconds from the dawn before hour 0's day to this hour of the island's clock (hours may run past 24).
static func real_at(hour: float) -> float:
	var d := _day()
	var x := hour - float(d.dawn)
	var k := floorf(x / 24.0)
	x -= k * 24.0
	var r: float = x * float(d.work_s) / float(d.work_h) if x <= float(d.work_h) else float(d.work_s) + (x - float(d.work_h)) * float(d.night_s) / float(d.night_h)
	return k * float(d.total) + r


## The clock hour at this many real seconds (the inverse of real_at).
static func hour_at(real: float) -> float:
	var d := _day()
	var k := floorf(real / float(d.total))
	var r := real - k * float(d.total)
	var x: float = r * float(d.work_h) / float(d.work_s) if r <= float(d.work_s) else float(d.work_h) + (r - float(d.work_s)) * float(d.night_h) / float(d.night_s)
	return float(d.dawn) + k * 24.0 + x


## A trip of `eff` by `who`, leaving at clock hour t: the hours it takes on the clock.
static func trip_hours(eff: float, who: String, t: float) -> float:
	ready()
	var sp := float(cfg.get("speed", {}).get(who, 4.0))
	return hour_at(real_at(t) + eff / maxf(0.01, sp)) - t


## How far along a trip is at `hour`, by real time (so a load moves at an even pace by day and night).
static func frac(left: float, arrive: float, hour: float) -> float:
	var a := real_at(left)
	var b := real_at(arrive)
	return clampf((real_at(hour) - a) / maxf(0.0001, b - a), 0.0, 1.0)
