class_name Coin
extends RefCounted
## Coin and goals for the first playable (v1.60). Rules only: this file draws nothing and
## knows nothing about the scene. Numbers are in data/coin.json; the brief is
## claude/playable-plan.md.
##
## The player starts with a purse. Each placed service costs coin. On every rent day each
## family pays rent by its wealth band (richer pays more). A short ladder of goals gives
## something to aim at; reaching one pays a reward and shows the next.

static var cfg := {}
static var purse := 0
static var goal := 0                 # which goal is being worked towards (cfg.goals.size() = all reached)
static var last_rent := 0            # what the last rent day brought in
static var rent_days := 0
static var clock := 0.0              # seconds since the last rent day


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/coin.json"))


## A new game: the starting purse, the first goal.
static func reset() -> void:
	ready()
	purse = int(cfg.start)
	goal = 0
	last_rent = 0
	rent_days = 0
	clock = 0.0


static func cost(kind: String) -> int:
	ready()
	return int(cfg.costs.get(kind, 0))


## Why this cannot be bought, or "".
static func cannot_afford(kind: String) -> String:
	if cost(kind) > purse:
		return "It costs %d coin and you have %d. Rent comes in on rent day." % [cost(kind), purse]
	return ""


## Pay for a service. False (and nothing paid) if the purse is too light.
static func pay(kind: String) -> bool:
	if cost(kind) > purse:
		return false
	purse -= cost(kind)
	return true


## Taking a service away gives part of its price back. Returns how much.
static func refund(kind: String) -> int:
	var back := int(floor(cost(kind) * float(cfg.refund_share)))
	purse += back
	return back


## What one rent day brings from these families (as Households.evaluate returns them).
static func rent(fams: Array) -> int:
	ready()
	var sum := 0
	for fam in fams:
		sum += int(cfg.rent.get(fam.band, 0))
	return sum


## Time passes (seconds, already multiplied by the game speed). Returns the rent collected if
## a rent day fell in it, otherwise -1.
static func tick(seconds: float, fams: Array) -> int:
	ready()
	clock += seconds
	if clock < float(cfg.rent.every_seconds):
		return -1
	clock = 0.0
	last_rent = rent(fams)
	purse += last_rent
	rent_days += 1
	return last_rent


## How one goal stands: {"name", "parts": [{"text", "have", "want", "done"}], "done"}.
static func goal_state(g: Dictionary, fams: Array) -> Dictionary:
	var parts := []
	var n := fams.size()
	if g.has("needs"):
		var with := 0
		for fam in fams:
			var all := true
			for need in g.needs:
				all = all and fam.needs.has(need) and bool(fam.needs[need].met)
			if all:
				with += 1
		parts.append({"text": "families with %s" % " and ".join(PackedStringArray(g.needs)), "have": with, "want": int(g.families), "done": with >= int(g.families)})
	elif g.has("families"):
		parts.append({"text": "families housed", "have": n, "want": int(g.families), "done": n >= int(g.families)})
	if g.has("prosperous_share"):
		var rich := 0
		for fam in fams:
			if fam.band == "prosperous":
				rich += 1
		var want := int(ceil(maxi(n, int(g.get("families", 0))) * float(g.prosperous_share)))
		parts.append({"text": "of them prosperous", "have": rich, "want": want, "done": n > 0 and rich >= want})
	var done := not parts.is_empty()
	for p in parts:
		done = done and p.done
	return {"name": str(g.name), "parts": parts, "done": done}


## Look at the goal being worked towards; if it is reached, pay its reward and move to the
## next (and so on, if that one is reached already). Returns the names of the goals just reached.
static func check_goals(fams: Array) -> Array:
	ready()
	var reached := []
	while goal < cfg.goals.size() and goal_state(cfg.goals[goal], fams).done:
		purse += int(cfg.goals[goal].get("reward", 0))
		reached.append(str(cfg.goals[goal].name))
		goal += 1
	return reached


## The small panel's text: purse, rent, and the goal with how far along it is.
static func panel(fams: Array, speed_factor := 1.0) -> String:
	ready()
	var t := "Coin: %d" % purse
	t += "\nRent: %d each rent day" % rent(fams)
	if speed_factor > 0.0:
		t += " (next in %d s)" % int(ceil(maxf(0.0, float(cfg.rent.every_seconds) - clock) / speed_factor))
	else:
		t += " (paused)"
	if goal >= cfg.goals.size():
		t += "\n\nEvery goal reached. The village is yours to grow."
		return t
	var st := goal_state(cfg.goals[goal], fams)
	t += "\n\nGoal %d of %d: %s" % [goal + 1, cfg.goals.size(), st.name]
	for p in st.parts:
		t += "\n  %s %d of %d %s" % ["done:" if p.done else "-", mini(int(p.have), int(p.want)) if p.done else int(p.have), int(p.want), p.text]
	var rw := int(cfg.goals[goal].get("reward", 0))
	if rw > 0:
		t += "\n  reward: %d coin" % rw
	return t
