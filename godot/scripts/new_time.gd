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
	if "--spreadnight" in ua:                              # T8's own switch
		cfg.get_or_add("spread_night", {})["on"] = true
	if "--nospreadnight" in ua:
		cfg.get_or_add("spread_night", {})["on"] = false


static var _kept := {}
static func _day() -> Dictionary:
	Coin.ready()
	var D: Dictionary = Coin.cfg.day
	var total := float(Coin.cfg.rent.every_seconds)
	if not _kept.is_empty() and _kept.total == total and _kept.dawn == D.dawn_hour and _kept.dusk == D.dusk_hour and _kept.night == D.night_from:   # (O11: asked for twice with every trip)
		return _kept
	var work_h := float(D.dusk_hour) - float(D.dawn_hour)
	var work_s := total * float(D.night_from)
	_kept = {"dawn": float(D.dawn_hour), "work_h": work_h, "work_s": work_s, "night_h": 24.0 - work_h, "night_s": total - work_s, "total": total, "dusk": float(D.dusk_hour), "night": float(D.night_from)}
	return _kept


## Real seconds from the dawn before hour 0's day to this hour of the island's clock (hours may run past 24).
static func real_at(hour: float, d := {}) -> float:              # (d: _day(), for who asks more than once)
	if d.is_empty():
		d = _day()
	var x := hour - float(d.dawn)
	var k := floorf(x / 24.0)
	x -= k * 24.0
	var r: float = x * float(d.work_s) / float(d.work_h) if x <= float(d.work_h) else float(d.work_s) + (x - float(d.work_h)) * float(d.night_s) / float(d.night_h)
	return k * float(d.total) + r


## The clock hour at this many real seconds (the inverse of real_at).
static func hour_at(real: float, d := {}) -> float:
	if d.is_empty():
		d = _day()
	var k := floorf(real / float(d.total))
	var r := real - k * float(d.total)
	var x: float = r * float(d.work_h) / float(d.work_s) if r <= float(d.work_s) else float(d.work_h) + (r - float(d.work_s)) * float(d.night_h) / float(d.night_s)
	return float(d.dawn) + k * 24.0 + x


## A trip of `eff` by `who`, leaving at clock hour t: the hours it takes on the clock.
static func trip_hours(eff: float, who: String, t: float) -> float:
	ready()
	var sp := float(cfg.get("speed", {}).get(who, 4.0))
	var d := _day()
	return hour_at(real_at(t, d) + eff / maxf(0.01, sp), d) - t


## How far along a trip is at `hour`, by real time (so a load moves at an even pace by day and night).
static func frac(left: float, arrive: float, hour: float) -> float:
	var d := _day()
	var a := real_at(left, d)
	var b := real_at(arrive, d)
	return clampf((real_at(hour, d) - a) / maxf(0.0001, b - a), 0.0, 1.0)


## T4: the month (1..12) of a sunrise counted from 1, and whether it is in its early half.
static func month(day: int) -> Dictionary:
	ready()
	var C: Dictionary = cfg.get("calendar", {})
	var per := maxi(1, int(C.get("per_month", 4)))
	var d0 := maxi(0, day - 1)
	var m := (int(C.get("start_month", 4)) - 1 + d0 / per) % 12 + 1
	return {"month": m, "early": (d0 % per) < per / 2}


## T4: "early April" / "late April".
static func month_words(day: int) -> String:
	if RealCarry.on:                                         # RC1: a month is a season; the top bar names it
		return RealCarry.season_words(day)
	var M := month(day)
	var C: Dictionary = cfg.get("calendar", {})
	var names: Array = C.get("months", [])
	return "%s %s" % [str(C.get("early", "early")) if bool(M.early) else str(C.get("late", "late")), str(names[int(M.month) - 1]) if names.size() >= 12 else str(M.month)]


static var _rx: RegEx = null

## T4: a text with the words for a day turned into the words for a week (whole words only, so "today" stays).
static func weekly(t: String) -> String:
	if not on or t == "" or cfg.get("words", {}).get("keep", []).any(func(k): return t.begins_with(str(k))):
		return t
	if _rx == null:
		_rx = RegEx.new()
		_rx.compile("\\b(Days|days|Day|day|daily|Daily)\\b")
	var pairs := {}
	for p in cfg.get("words", {}).get("pairs", []):
		pairs[str(p[0])] = str(p[1])
	var out := ""
	var last := 0
	for m in _rx.search_all(t):
		out += t.substr(last, m.get_start() - last) + str(pairs.get(m.get_string(), m.get_string()))
		last = m.get_end()
	return out + t.substr(last)


## T4: every label and button under `root` says week for day (the original text is kept, so switching back works).
static var _ever := false

static func weekly_tree(root: Node) -> void:
	if root == null or not (on or _ever):
		return
	_ever = true
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is Label or n is Button or n is RichTextLabel:
			var cur: String = n.text
			var orig: String = n.get_meta("t4_orig", "")
			var made: String = n.get_meta("t4_made", "")
			if cur == made and int(n.get_meta("t4_on", -1)) == int(on):   # FPS2: (the same words as last time, and changed already)
				continue
			n.set_meta("t4_on", int(on))
			if cur != made:                                    # the game wrote a new text: that is the original now
				orig = cur
				n.set_meta("t4_orig", orig)
			var want := weekly(orig) if on else orig
			if want != cur:
				n.text = want
			n.set_meta("t4_made", want)


## The foods carried live, as crates: with Real carrying only its own list (fish), otherwise every food of T5.
static func foods() -> Array:
	ready()
	if RealCarry.on:
		RealCarry.ready()
		return RealCarry.cfg.get("live_foods", {}).get("foods", ["fish"])
	return cfg.get("foods", ["fish"])


## O11 step 3: everything that is carried live, by the records' names: the foods, and what is sold besides (fuel = firewood).
static func goods() -> Array:
	return foods() + GoodsLive.keys()


## Is every food live (T5)? With Real carrying: when its own list (real_carry.json live_foods) has them all, as since K3 (26 Dec 2026).
static func all_live() -> bool:
	if not on:
		return false
	if not RealCarry.on:
		return true
	var mine := foods()
	return (cfg.get("foods", ["fish"]) as Array).all(func(g): return mine.has(g))
