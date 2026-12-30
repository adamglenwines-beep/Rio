class_name DayLength
extends RefCounted
## WINTER1 (31 Dec 2026): dark earlier in winter, later in summer. Rules only: nothing here draws. Numbers: data/day_length.json.
## The clock, and all that people do by it, stays as it is. Only the light has an hour of its own: light(). The sun, the lamps, the light sliders' three sets and the touches of the hour all go by that one
## (main.gd light_h), so each of them comes when the sun stands where it always stood for it. A morning is as before; the afternoon is longer or shorter, and the night takes the rest.
## In the rules one thing asks: LieOff.dark(), when a boat has to wait for daylight.

const NOON := 12.0
const SET := 18.0                          # the hour at which the sun sets when nothing is moved (main.gd _apply_time), and
const RISE := 30.0                         # when it rises again

static var cfg := {}
static var mode := "seasons"
static var _kept := []                     # what the last answer of evening() was worked out for, and the answer


static func ready() -> void:
	if not cfg.is_empty():
		return
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/day_length.json"))
	mode = str(cfg.mode)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--daylight=") and a.trim_prefix("--daylight=") in MODES:
			mode = a.trim_prefix("--daylight=")


const MODES := ["seasons", "winter", "summer", "same"]

## The button in Test tools.
static func next_mode() -> void:
	ready()
	mode = MODES[(MODES.find(mode) + 1) % MODES.size()]


## So many hours later than at 18:00 (minus: earlier) the sun sets on this day of the island (Records.today). Always 0 without Real carrying: that day has no seasons.
static func evening(day := -1) -> float:
	ready()
	if not RealCarry.on:                                       # (asked before its ready(), which would switch it on under a rule test)
		return 0.0
	RealCarry.ready()
	if day < 0:
		day = Records.today
	var Z: Dictionary = RealCarry.cfg.seasons
	var per := maxi(1, int(Z.per_season))
	if _kept.size() == 4 and _kept[0] == day and _kept[1] == mode and _kept[2] == per:
		return _kept[3]
	var out := 0.0
	match mode:
		"seasons":
			var d := maxi(0, day - 1)
			out = _of(Z.names, d / per, float(d % per + 1) / (per + 1))
		"winter", "summer":
			out = float(cfg.hours.get(mode.capitalize(), 0.0))
	_kept = [day, mode, per, out]
	return out


## Season number `n`, `u` of the way through it (0 to 1).
static func _of(names: Array, n: int, u: float) -> float:
	var H: Dictionary = cfg.hours
	var one := str(names[n % names.size()])
	if H.has(one):
		return float(H[one])
	return lerpf(float(H.get(str(names[posmod(n - 1, names.size())]), 0.0)), float(H.get(str(names[(n + 1) % names.size()]), 0.0)), u)


## The hour whose light there is at this hour of the clock: 18 when the sun sets, whenever that is. Hours may run on past midnight, and the hours before 6:00 belong to the night that `day` ends with.
static func light(hour: float, day := -1) -> float:
	var off := evening(day)
	var h := _from_six(hour)
	if off == 0.0 or h <= NOON:
		return hour
	var to: float = remap(h, NOON, SET + off, NOON, SET) if h <= SET + off else remap(h, SET + off, RISE, SET, RISE)
	return hour - h + to


## The other way round: when does the clock show this light?
static func clock(light_hour: float, day := -1) -> float:
	var off := evening(day)
	var h := _from_six(light_hour)
	if off == 0.0 or h <= NOON:
		return light_hour
	var to: float = remap(h, NOON, SET, NOON, SET + off) if h <= SET else remap(h, SET, RISE, SET + off, RISE)
	return light_hour - h + to


## The hour the lamps behind the windows go by (WindowLights): lit with the dark, put out by the clock.
static func window(hour: float, day := -1) -> float:
	var off := evening(day)
	var h := _from_six(hour)
	var from := SET - 1.0                                      # between these two they are lit: with the dark, one by one as ever
	var to := SET + 0.9
	var bed := maxf(float(cfg.bed), to + off + 0.3)            # (so late a dusk that they would be lit after it: 0.3 hours for the rest)
	if off == 0.0 or h <= NOON or h >= bed:
		return hour
	if h <= from + off:
		h = remap(h, NOON, from + off, NOON, from)
	elif h <= to + off:
		h -= off
	else:
		h = remap(h, to + off, bed, to, bed)
	return hour - _from_six(hour) + h


static func _from_six(hour: float) -> float:
	return fposmod(hour - 6.0, 24.0) + 6.0


## The part of that day (0 = dawn, 1 = the next one) at which it gets dark: Coin's night_from when nothing is moved.
static func dark_from(day := -1) -> float:
	Coin.ready()
	var off := evening(day)
	if off == 0.0:
		return float(Coin.cfg.day.night_from)
	return NewTime.real_at(float(Coin.cfg.day.dusk_hour) + off) / float(Coin.cfg.rent.every_seconds)


## "16:30": when the sun sets on that day.
static func sunset_words(day := -1) -> String:
	var n := roundi((SET + evening(day)) * 60.0)
	return "%d:%02d" % [n / 60, n % 60]


static func button_words() -> String:
	ready()
	return "%s: %s" % [cfg.words.button, str(cfg.words[mode]) % sunset_words()]
