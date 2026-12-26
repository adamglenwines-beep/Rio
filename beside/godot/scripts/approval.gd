class_name Approval
extends RefCounted
## Approval (G6): how content a town is, 0 to 100. Rules only; numbers in data/approval.json.
##
## Manor Lords is the model: approval comes from how well needs are met, from variety of food,
## from the church and the tavern, and falls when families have nowhere to live; it decides
## how fast new families come, and a town held very low for days loses families.
## Each town has its own score (the towns are separate).

static var cfg := {}


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/approval.json"))


## The score from a town's facts:
##   {"families", "wealth" (share of needs met, 0..1), "foods" (kinds of food that reach at least
##    variety_share of the families), "faith_step" (0 none, 1 shrine, 2 chapel, 3 church),
##    "osteria" (wine is being served), "waiting" (families with no plot), "broke" (the purse is
##    empty and upkeep is more than rent)}
## Returns {"score": 0..100, "parts": [{"text", "points"}]} (the parts add up to the score
## before it is held between 0 and 100).
static func score(f: Dictionary) -> Dictionary:
	ready()
	var parts := [{"text": "a town to start with", "points": int(cfg.base)}]
	var n := int(f.get("families", 0))
	if n > 0:
		var w := float(f.get("wealth", 0.0))
		parts.append({"text": "needs met %d%%" % int(round(w * 100.0)), "points": int(round((w - float(cfg.needs_middle)) * float(cfg.needs_weight)))})
		var extra := clampi(int(f.get("foods", 0)) - 1, 0, int(cfg.variety_most))
		if extra > 0:
			parts.append({"text": "%d kinds of food" % (extra + 1), "points": extra * int(cfg.variety_each)})
		var step := clampi(int(f.get("faith_step", 0)), 0, 3)
		if int(cfg.faith[step]) != 0:
			parts.append({"text": ["no shrine, chapel or church", "a shrine", "a chapel", "a church"][step], "points": int(cfg.faith[step])})
		if bool(f.get("osteria", false)):
			parts.append({"text": "wine at the osteria", "points": int(cfg.osteria)})
	var waiting := int(f.get("waiting", 0))
	if waiting > 0:
		parts.append({"text": "%d famil%s waiting for a plot" % [waiting, "y" if waiting == 1 else "ies"], "points": -mini(waiting * int(cfg.waiting_each), int(cfg.waiting_most))})
	if bool(f.get("broke", false)):
		parts.append({"text": "the town cannot pay its upkeep", "points": -int(cfg.broke)})
	var total := 0
	for p in parts:
		total += int(p.points)
	return {"score": clampi(total, 0, 100), "parts": parts}


## How fast families come, as a multiple of the plain pace. The first few come at the plain
## pace whatever the town is like; under `stop_below` nobody comes; from there to 100 the pace
## climbs in a straight line from rate_low to rate_high.
static func rate(n_families: int, approval: float) -> float:
	ready()
	Play.ready()
	if n_families < int(Play.cfg.arrivals.first_families):
		return 1.0
	if approval < float(cfg.stop_below):
		return 0.0
	return lerpf(float(cfg.rate_low), float(cfg.rate_high), clampf((approval - float(cfg.stop_below)) / maxf(1.0, 100.0 - float(cfg.stop_below)), 0.0, 1.0))


## Seconds until the next family at this speed setting (0 = nobody is coming).
static func arrival_seconds(n_families: int, approval: float, speed: String) -> float:
	var r := rate(n_families, approval) * float(Play.cfg.arrivals.speeds.get(speed, 1.0))
	return 0.0 if r <= 0.0 else float(Play.cfg.arrivals.seconds) * RealCarry.arrival_wait(n_families) / r


## A rent day passes in a town with this approval. `book` (the town's book) keeps count of the
## days spent under `leave_below`. Returns how many families leave today (0 or leave_each).
## The first families never leave.
static func day(book: Dictionary, approval: float, n_families: int) -> int:
	ready()
	if not bool(cfg.leaving) or approval >= float(cfg.leave_below) or n_families <= int(Play.cfg.arrivals.first_families):
		book["low_days"] = 0
		return 0
	book["low_days"] = int(book.get("low_days", 0)) + 1
	if int(book.low_days) < int(cfg.leave_after_days):
		return 0
	return mini(int(cfg.leave_each), n_families - int(Play.cfg.arrivals.first_families))


## The hover panel's lines.
static func lines(result: Dictionary, n_families: int) -> String:
	ready()
	var t := "Approval: %d%%" % int(result.score)
	for p in result.parts:
		t += "\n  %s%d  %s" % ["+" if int(p.points) >= 0 else "", int(p.points), str(p.text)]
	var r := rate(n_families, float(result.score))
	t += "\n" + ("Nobody new comes under %d%%." % int(cfg.stop_below) if r <= 0.0 else "Families come at %.1f times the plain pace." % r)
	if bool(cfg.leaving):
		t += "\nUnder %d%% for %d rent days running, a family leaves each day." % [int(cfg.leave_below), int(cfg.leave_after_days)]
	return t
