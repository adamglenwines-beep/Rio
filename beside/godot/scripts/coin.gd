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
## F1: the purse, the goal and the rent figures belong to a town (its book, towns.gd). The
## names below read and write the ACTIVE town's book, so one-town code and the tests read as
## before; the game passes a town's number to the functions that take `tid`.
static var purse: int:
	get: return int(Towns.book().purse)
	set(v): Towns.book().purse = v
static var goal: int:                # which goal is being worked towards (the list's size = all reached)
	get: return int(Towns.book().goal)
	set(v): Towns.book().goal = v
static var last_rent: int:           # what the last rent day brought in
	get: return int(Towns.book().last_rent)
	set(v): Towns.book().last_rent = v
static var last_upkeep: int:         # what the placed buildings cost on the last rent day (A3)
	get: return int(Towns.book().last_upkeep)
	set(v): Towns.book().last_upkeep = v
static var kept: Array:              # the kinds of the town's placed buildings, for upkeep (set by the game before each rent day)
	get: return Towns.book().kept
	set(v): Towns.book().kept = v
static var rent_days: int:
	get: return int(Towns.book().rent_days)
	set(v): Towns.book().rent_days = v
static var clock := 0.0              # seconds since the last rent day (one clock for the whole island: the day)


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/coin.json"))


## A new game: the starting purse, the first goal.
static func reset() -> void:
	ready()
	Towns.reset_books()
	Routes.reset()
	Records.reset()
	Suggest.reset()
	PlotDraw.reset()                                          # plot drawing: a new game has no zones (the switch stays as it is)
	BuildingWorks.reset()                                     # U1
	LiveFish.reset()                                          # L2                                           # P1: a new game has asked for no plots yet
	purse = int(cfg.start)
	clock = 0.0


## The goals of a town: the first town's list, or the list for towns founded later.
static func goals_of(tid := -1) -> Array:
	ready()
	return cfg.get(str(Towns.book(tid).get("goals", "goals")), cfg.goals)


static func cost(kind: String) -> int:
	ready()
	return int(cfg.costs.get(kind, 0))


## Stone a thing costs on top of its coin (A3; the town's stock is in Trades.stock).
static func cost_stone(kind: String) -> int:
	ready()
	return int(ceil(int(cfg.get("stone_costs", {}).get(kind, 0)) * Towns.effect("stone_cost_factor")))   # G8: the active town's perks


## W2: lime a thing costs on top of its coin and stone (coin.json lime_costs); none while lime is switched off.
static func cost_lime(kind: String) -> int:
	ready()
	return int(cfg.get("lime_costs", {}).get(kind, 0)) if Lime.on else 0


## "30 coin" or "120 coin + 6 stone".
static func price(kind: String) -> String:
	if Towns.is_well(kind) and Towns.books.has(0) and bool(Towns.book(0).placed) and bool(cfg.get("founding_well_free", true)):
		return "free: founds a new town"                      # issue 21
	if (cfg.get("price_words", {}) as Dictionary).has(kind):   # plan H1: a pier costs by its length
		return str(cfg.price_words[kind])
	var t := "%d coin" % cost(kind)
	if cost_stone(kind) > 0:
		t += " + %d stone" % cost_stone(kind)
		if Origins.luxury_for(kind) > 0:                        # X2
			t += " (%d %s)" % [Origins.luxury_for(kind), Origins.name_of(str(Origins.cfg.luxury.origin))]
	if cost_lime(kind) > 0:
		t += " + %d lime" % cost_lime(kind)
	return t


## Why this cannot be bought, or "".
static func cannot_afford(kind: String, tid := -1) -> String:
	var b := Towns.book(tid)
	var whose := "you have" if Towns.books.size() < 2 else "%s has" % (str(b.name) if str(b.name) != "" else "this town")
	if cost(kind) > int(b.purse):
		return "It costs %d coin and %s %d. Rent comes in on rent day." % [cost(kind), whose, int(b.purse)]
	if cost_stone(kind) > int(b.stock.get("stone", 0)):
		return "It needs %d stone and the town has %d. Quarry families cut stone every rent day." % [cost_stone(kind), int(b.stock.get("stone", 0))]
	if cost_lime(kind) > int(b.stock.get("lime", 0)):          # W2
		return "It needs %d lime and the town has %d. A lime kiln burns stone and wood into lime." % [cost_lime(kind), int(b.stock.get("lime", 0))]
	if Origins.luxury_for(kind) > Origins.luxury_held(b):      # X2
		var lux := Origins.name_of(str(Origins.cfg.luxury.origin))
		return "%d pieces of its stone must be %s and the town has %d. %s is quarried at its spot on Palmaria (one piece in %d); bring it by boat." % [Origins.luxury_for(kind), lux, Origins.luxury_held(b), lux, int(Origins.cfg.rare_every)]
	return ""


static var last_stone := ""      # M1: the origin most of the stone of the last building paid for had ("" = it took none)

## Pay for a service from a town's purse and stock. False (and nothing paid) if it cannot.
static func pay(kind: String, tid := -1) -> bool:
	if cannot_afford(kind, tid) != "":
		return false
	var b := Towns.book(tid)
	b.purse = int(b.purse) - cost(kind)
	Records.note(int(b.id), "coin", "building", cost(kind))
	last_stone = ""
	if cost_stone(kind) > 0:
		var lux_n := Origins.take_of(b, str(Origins.cfg.get("luxury", {}).get("origin", "")), Origins.luxury_for(kind))   # X2: the Portoro in it comes off the town's Portoro
		b.stock["stone"] = int(b.stock.get("stone", 0)) - lux_n
		last_stone = Origins.main(Origins.spend(b, cost_stone(kind) - lux_n))   # M1: what the building is made of
		b.stock["stone"] = int(b.stock.get("stone", 0)) + lux_n   # (the whole price comes off just below)
		b.stock["stone"] = int(b.stock.get("stone", 0)) - cost_stone(kind)
		Records.note(int(b.id), "stone", "building", cost_stone(kind))
	if cost_lime(kind) > 0:                                    # W2
		b.stock["lime"] = int(b.stock.get("lime", 0)) - cost_lime(kind)
		Records.note(int(b.id), "lime", "building", cost_lime(kind))
	return true


## What the placed buildings cost each rent day (A3). `kinds`: their kinds.
static func upkeep(kinds: Array) -> int:
	ready()
	var sum := 0.0                                           # M1: a small building may cost a part of a coin; the town's sum is rounded
	for k in kinds:
		sum += float(cfg.get("upkeep", {}).get(k, 0))
	return int(floor(sum + 0.5))


## One kind's upkeep as written on its card: a whole number, or a part of a coin (M1).
static func upkeep_text(kind: String) -> String:
	ready()
	var u := float(cfg.get("upkeep", {}).get(kind, 0))
	return str(int(u)) if is_equal_approx(u, floorf(u)) else ("%.2f" % u)


## What the town itself costs each rent day for its `n` families (F2): lanes, wells and the
## watch cost more the bigger the town. per_family coin each, and every family past `crowd_from`
## costs `crowd_extra` more; rounded down.
static func upkeep_town(n: int) -> int:
	ready()
	var U: Dictionary = cfg.get("upkeep", {})
	return int(floor(n * float(U.get("per_family", 0.0)) + maxi(0, n - int(U.get("crowd_from", 0))) * float(U.get("crowd_extra", 0.0))))


## The hour of the day at this part of a rent day (F2). 0 = dawn; the working day runs to
## `night_from`, where dusk falls; the rest is the night, which passes quickly. The sun, the
## top bar's clock and the boats all read this.
static func hour(phase: float) -> float:
	ready()
	var D: Dictionary = cfg.day
	var nf := clampf(float(D.night_from), 0.05, 1.0)
	if phase <= nf:
		return lerpf(float(D.dawn_hour), float(D.dusk_hour), phase / nf)
	return fposmod(lerpf(float(D.dusk_hour), float(D.dawn_hour) + 24.0, (phase - nf) / maxf(0.001, 1.0 - nf)), 24.0)


## Taking a service away gives part of its price back. Returns how much.
static func refund(kind: String, tid := -1) -> int:
	var back := int(floor(cost(kind) * float(cfg.refund_share)))
	var b := Towns.book(tid)
	b.purse = int(b.purse) + back
	Records.note(int(b.id), "coin", "back", back)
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
	return rent_day(fams)


## Has a rent day come? Time passes for the whole island (F1): the game then calls rent_day
## for each town with that town's families.
static func day_due(seconds: float) -> bool:
	ready()
	clock += seconds
	if clock < float(cfg.rent.every_seconds):
		return false
	clock = 0.0
	return true


## One rent day in one town: rent comes in from its families, upkeep goes out for its
## buildings (book.kept); the purse never goes below nothing.
static func rent_day(fams: Array, tid := -1) -> int:
	var b := Towns.book(tid)
	b.last_rent = rent(fams)
	b.last_upkeep = upkeep(b.kept) + int(floor(upkeep_town(fams.size()) * Towns.effect("town_upkeep_factor", tid)))
	var before := int(b.purse)
	b.purse = maxi(0, int(b.purse) + int(b.last_rent) - int(b.last_upkeep))
	Records.note(int(b.id), "coin", "rent", int(b.last_rent))
	Records.note(int(b.id), "coin", "upkeep", before + int(b.last_rent) - int(b.purse))   # what was really paid: the purse stops at nothing
	b.rent_days = int(b.rent_days) + 1
	return int(b.last_rent)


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
static func check_goals(fams: Array, tid := -1) -> Array:
	ready()
	var reached := []
	var b := Towns.book(tid)
	var list := goals_of(tid)
	while int(b.goal) < list.size() and goal_state(list[int(b.goal)], fams).done:
		b.purse = int(b.purse) + int(list[int(b.goal)].get("reward", 0))
		Records.note(int(b.id), "coin", "reward", int(list[int(b.goal)].get("reward", 0)))
		reached.append(str(list[int(b.goal)].name))
		b.goal = int(b.goal) + 1
	return reached


## The small panel's text: purse, rent, and the goal with how far along it is.
static func panel(fams: Array, speed_factor := 1.0) -> String:
	ready()
	var goals: Array = goals_of()
	var t := "Coin: %d" % purse
	t += "\nRent: %d each rent day, upkeep %d (buildings %d, town %d)" % [rent(fams), upkeep(kept) + int(floor(upkeep_town(fams.size()) * Towns.effect("town_upkeep_factor"))), upkeep(kept), int(floor(upkeep_town(fams.size()) * Towns.effect("town_upkeep_factor")))]
	if speed_factor > 0.0:
		t += " (next in %d s)" % int(ceil(maxf(0.0, float(cfg.rent.every_seconds) - clock) / speed_factor))
	else:
		t += " (paused)"
	if goal >= goals.size():
		t += "\n\nEvery goal reached. The village is yours to grow."
		return t
	var st := goal_state(goals[goal], fams)
	t += "\n\nGoal %d of %d: %s" % [goal + 1, goals.size(), st.name]
	for p in st.parts:
		t += "\n  %s %d of %d %s" % ["done:" if p.done else "-", mini(int(p.have), int(p.want)) if p.done else int(p.have), int(p.want), p.text]
	var rw := int(goals[goal].get("reward", 0))
	if rw > 0:
		t += "\n  reward: %d coin" % rw
	return t
