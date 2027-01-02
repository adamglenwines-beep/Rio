class_name Coming
extends RefCounted
## COMING1 (30 Dec 2026): what is about to happen in the town that is shown, and in how many sunrises. Rules only, no drawing (coming_row.gd), and nothing is
## remembered: it reads what the game's own rules already know (TradePost, Feast, TunaRun, Chart) and changes nothing. So there is nothing to save, and nothing to
## clear for a new game or a load. Numbers and words: data/coming.json.
## One that comes: {"kind": ship | feast | tuna | home, "in": sunrises still to go, 0 = today, "id": the exploring trip's number}.

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/coming.json"))
		if "--nocoming" in OS.get_cmdline_user_args():
			cfg.on = false


## What comes to town `tid`, the nearest first, at most `most`. f = the field.
static func list(f, tid: int) -> Array:
	ready()
	if not bool(cfg.on):
		return []
	var out := []
	var add := func(kind: String, n: int, more := {}) -> void:
		if n >= 0:
			var e := {"kind": kind, "in": n}
			e.merge(more)
			out.append(e)
	if f.has_trade_post(tid):
		var n := ship_in(int((Towns.book(tid).get("post", {}) as Dictionary).get("days", 0)), f.day_phase())
		while RoughSea.closed(f, RoughSea.day() + n, Vector2.INF, tid):   # ROUGH1: not on a day with a rough sea, where its dock is not calm
			n += 1
		add.call("ship", n)
	if Feast.may(f, tid):
		add.call("feast", feast_in(Records.today, Coin.clock))
	if tartanas(f, tid) > 0:
		add.call("tuna", tuna_in(Records.today))
	var trip := next_home()
	if not trip.is_empty():
		add.call("home", home_in(trip, Coin.clock), {"id": int(trip.id)})
	return first(out)


## Sorted, and no more than the row holds.
static func first(all: Array) -> Array:
	ready()
	var order: Array = cfg.order
	var out := all.duplicate()
	out.sort_custom(func(a, b): return int(a["in"]) < int(b["in"]) or int(a["in"]) == int(b["in"]) and order.find(a.kind) < order.find(b.kind))
	return out.slice(0, int(cfg.most))


## The trading ship: post_days = the days since it last called (TradePost), phase = how much of today is over. Once it has sailed off again the next one counts.
static func ship_in(post_days: int, phase: float) -> int:
	TradePost.ready()
	var every := int(TradePost.cfg.ship.every_days)
	var n := maxi(0, every - 1 - post_days)
	return every if n == 0 and phase >= float(TradePost.cfg.ship.sail.out_to) else n


## The evening of lights on the water: today until the last light is out; -1 = never.
static func feast_in(today: int, clock: float) -> int:
	if Feast.is_day(today) and clock < Feast.bell() + float(Feast.cfg.times.last):
		return 0
	for n in range(1, year() + 1):
		if Feast.is_day(maxi(1, today) + n):
			return n
	return -1


## The tuna: -1 while they are here (then the small tuna beside the season says so, TUNA1), and when they never come.
static func tuna_in(today: int) -> int:
	if TunaRun.each(today) > 0:
		return -1
	for n in range(1, year() + 1):
		if TunaRun.each(maxi(1, today) + n) > 0:
			return n
	return -1


## The boat sent out to explore that is home first; {} = none is away. (A route's boat that was called home is no explorer: it has no island.)
static func next_home() -> Dictionary:
	var out := {}
	for t in Chart.trips:
		if (str(t.isle) != "" or t.has("own")) and (out.is_empty() or Chart.told_whole(t) - float(t.gone) < Chart.told_whole(out) - float(out.gone)):
			out = t
	return out


static func home_in(t: Dictionary, clock: float) -> int:
	return int((clock + maxf(0.0, Chart.told_whole(t) - float(t.gone))) / GameClock.day())


## The weeks of a year: a sunrise is a week.
static func year() -> int:
	RealCarry.ready()
	return int(RealCarry.cfg.seasons.per_season) * (RealCarry.cfg.seasons.names as Array).size()


## How many tartanas of that town fish: without one the tuna only swim past.
static func tartanas(f, tid: int) -> int:
	var w: Dictionary = f.trade_by.get(tid, f.trade if tid == Towns.active else {})
	var n := 0
	for h in w.get("tartanas_out", {}):
		n += int(w.tartanas_out[h])
	return n


## Where a click on it leads. INF = nowhere.
static func place(f, tid: int, e: Dictionary) -> Vector2:
	match str(e.kind):
		"feast":
			return Feast.middle(f, tid)
		"ship":
			var ship = f._trade_ships.get(tid)
			if is_instance_valid(ship) and ship.visible:
				return Vector2(ship.global_position.x, ship.global_position.z)
			return _site(f, tid, "trade_post")
		"home":
			for t in Chart.trips:
				if int(t.id) == int(e.get("id", -1)):
					return Chart.at(t).at
		"tuna":
			for b in f.boats_node.get_children() if f.boats_node != null else []:
				if str(b.get_meta(&"big_boat", "")) == "tartana" and (b as Node3D).visible:
					return Vector2(b.global_position.x, b.global_position.z)
	return _site(f, tid, "dock")


static func _site(f, tid: int, kind: String) -> Vector2:
	for s in f.services:
		if str(s.kind) == kind and int(s.get("town", 0)) == tid:
			return s.at
	return Vector2.INF


## What the mouse says.
static func words(e: Dictionary) -> String:
	ready()
	var W: Dictionary = cfg.words
	var n := int(e["in"])
	var when := str(W.evening if e.kind == "feast" else W.today) if n == 0 else str(W.next) if n == 1 else str(W.later).format({"n": n})
	return str(W.line).format({"what": W.what[e.kind], "when": when})
