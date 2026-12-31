class_name ProdWork
extends RefCounted
## NUM1 (31 Dec 2026): who works at a good now, for the Production screen, the chain and "Change work": who has only just begun (and when that shows), who stands idle and why, what one family makes and uses,
## and how many more families the town could use (the same number as "Add 3 potter families" on the Production screen). Reads the records and what the finder of the first cause looks at (FixFacts.facts); changes nothing, draws nothing, and runs only when a screen asks.

const STILL := ["enough", "store_full", "winter", "growing"]      # (reasons of a house's own choice or of the season for which it does stand still; the others that are "soft" only make it bring less)
const NOT_HOUSES := ["service", "route", "waits", "market", "outpost", "trade"]      # (what stands in a day's list of the idle besides houses: how its id begins)


static var _kept = null      # (a dictionary while `together` runs)

## The box "Change work" asks the same of every trade: within this one call each thing is looked up once (measured: 90 ms for all trades before).
static func together(c: Callable) -> void:
	_kept = {}
	c.call()
	_kept = null


static func _once(what: String, c: Callable) -> Variant:
	if _kept == null:
		return c.call()
	if not _kept.has(what):
		_kept[what] = c.call()
	return _kept[what]


static func _facts(tid: int) -> Dictionary:
	return _once("facts %d" % tid, func() -> Dictionary: return FixFacts.facts.call(tid))


# ---------------------------------------------------------------- who has just begun

## How many families of this house were at this good on that day: those that worked, rested or stood idle.
static func _then(e: Dictionary, id: String, key: String, sides := ["makers", "idle"]) -> int:
	var at_it := 0                                            # (those that worked; who rests for a part of the week stands among them: "of")
	var still := 0
	for side in sides:
		for m in e.get(side, []):
			if str(m.get("id", "")) != id or not Records._same(str(m.get("key", m.get("good", ""))), key):
				continue
			if side == "makers" or m.has("of"):
				at_it = maxi(at_it, int(m.get("of", m.get("n", 0))))
			elif not bool(m.get("soft", false)):
				still += int(m.get("n", 0))
			elif str(m.reason) in STILL:                           # (who stops at the limit is among the makers of that day too)
				at_it = maxi(at_it, int(m.get("n", 0)))
	return at_it + still


## Families that took this work up (or moved in where it is done) and whose work does not show in the numbers yet: {"n", "left": in how many sunrises it shows, "among": so many of them stand among the last day's makers already, but had made nothing yet}. {} = none. Who has begun and still waits for the first material counts too: if none comes, the next sunrise has him among the idle, with the reason.
## Measured (tests/qa/one_wanted.gd, part WHEN): who only gathers, digs or fishes shows at the next sunrise; who works a material up (pots, clothing, furniture, bread) has to be brought it first, and shows at the one after (`slow`).
static func begun(ids: Array, key: String, house := "") -> Dictionary:
	return _once("begun %s %s %s" % [ids, key, house], _begun.bind(ids, key, house))


static func _begun(ids: Array, key: String, house: String) -> Dictionary:
	if not FixFacts.facts.is_valid() or key == "food":
		return {}
	var late := slow(key)
	var n := 0
	var left := 0
	var among := 0
	for tid in ids:
		var days: Array = Records.days.get(int(tid), [])
		if days.is_empty():
			continue
		var C: Dictionary = _facts(int(tid))
		var seen := {}
		for m in C.get("work", {}).get("makers", []) + (C.get("work", {}).get("why", []) as Array).filter(func(w): return str(w.reason) == "no_input"):
			var id := str(m.get("id", ""))
			if seen.has(id) or house != "" and id != house or not C.houses.has(id) or int(m.get("n", 0)) <= 0 or not Records._same(key_of(m), key):
				continue
			seen[id] = true
			var now := (C.fams as Array).filter(func(fam): return str(fam.house) == id).size()
			var before := 0                                       # (the most of the week before: a house that stood still for a day, its shelf full, is not new when it goes on)
			for k in range(maxi(0, days.size() - 8), days.size() - 1):
				before = maxi(before, _then(days[k], id, key))
			var was := maxi(before, _then(days[-1], id, key))
			if now > was:
				n += now - was
				left = maxi(left, 2 if late else 1)
			elif late and was > before:
				n += was - before
				among += mini(was - before, _then(days[-1], id, key, ["makers"]))
				left = maxi(left, 1)
	return {} if n <= 0 else {"n": n, "left": left, "among": among}


## Does what they make show a sunrise later, because a material has to be brought to them first?
static func slow(key: String) -> bool:
	return not uses(ProdFacts.trade_of(key)).is_empty()


static func key_of(m: Dictionary) -> String:
	return str(m.good) if bool(m.get("stored", false)) else Records.day_key(str(m.good))


## "3 new families: shows in 2 weeks".
static func begun_words(B: Dictionary) -> String:
	var W: Dictionary = CardKit.cfg.production.soon
	return NewTime.weekly((str(W.who_one) if int(B.n) == 1 else str(W.who) % int(B.n)) + ": " + when(B))


static func when(B: Dictionary) -> String:
	var W: Dictionary = CardKit.cfg.production.soon
	return str(W.one) if int(B.left) <= 1 else str(W.more) % int(B.left)


# ---------------------------------------------------------------- who stands idle

## The families whose work this good is and who did not work at it on the last day: {"n", "why": in a few words, "words": as the day's list has it, "at", "hard": not of their own choice}. {} = none.
static func idle(ids: Array, key: String) -> Dictionary:
	var best := {}
	var n := 0
	for w in Records.latest_idle(ids):
		var id := str(w.get("id", ""))
		if not Records._same(str(w.get("key", w.get("good", ""))), key) or NOT_HOUSES.any(func(p): return id.begins_with(p)) or int(w.get("n", 0)) <= 0:
			continue
		var why := str(w.reason)
		if bool(w.get("soft", false)) and not why in STILL:
			continue
		n += int(w.n)
		if best.is_empty() or int(w.n) > int(best.most):
			best = {"most": int(w.n), "why": why_words(w), "words": Records.idle_words(w), "at": w.get("at"), "hard": not bool(w.get("soft", false)), "reason": why}
	if not best.is_empty():
		best["n"] = n
	return best


static func why_words(w: Dictionary) -> String:
	if str(w.reason) == "no_input" and str(w.get("input", "")) != "":
		return str(CardKit.cfg.production.idle.no_input) % Records.name_of(str(w.input))
	return str(CardKit.cfg.production.idle.get(str(w.reason), Records.cfg.idle.get(str(w.reason), str(w.reason))))


## How many buildings that make it stand in these towns (a mill, a lime kiln, a salting house).
static func works(ids: Array, key: String) -> int:
	var kind := ProdFacts.trade_of(key)
	if kind == "" or Trades.cfg.trades.has(kind) or not FixFacts.facts.is_valid():
		return 0
	var n := 0
	for tid in ids:
		n += (_facts(int(tid)).services as Array).filter(func(s): return str(s.kind) == kind and not bool(s.site)).size()
	return n


# ---------------------------------------------------------------- what a family makes, and how many more would help

## What one family of this trade makes in a day: [[key, n]] (its own share included). near: how its house lies ({} = in a good place).
static func makes(trade: String, near := {}, tid := -1) -> Array:
	Trades.ready()
	var T = Trades.cfg.trades.get(trade)
	if not (T is Dictionary):
		return []
	var out := []
	var more := int(Towns.yields(tid).get(trade, 0)) if tid >= 0 and Towns.on else 0
	if T.has("feeds"):
		var n := Trades.supplies(trade, near) if not near.is_empty() else 0
		out.append([Records.day_key(str(T.good)), (n if n > 0 else int(T.feeds)) + more])
	if str(T.get("makes", "")) != "":
		out.append([str(T.makes), int(T.get("yield", 1)) + (0 if T.has("feeds") else more)])
	if T.get("also") is Dictionary:
		out.append([str(T.also.good), int(T.also.each)])
	return out


## What it uses up for that: [[key, n]].
static func uses(trade: String) -> Array:
	var T = Trades.cfg.trades.get(trade)
	return [[str(T.uses.good), int(T.uses.each)]] if T is Dictionary and T.get("uses") is Dictionary else []


## How many families work at this trade in a town now.
static func here(tid: int, trade: String) -> int:
	if not FixFacts.facts.is_valid():
		return 0
	var C: Dictionary = _facts(tid)
	return (C.fams as Array).filter(func(fam): return str((C.houses.get(str(fam.house), {}) as Dictionary).get("use", "")) == trade).size()


## How many more families of this trade the town could use, going by the last day: {"n", "why": "" / "idle" (those there are stand idle: more would not help) / "barred" (enough is made, it does not reach them), "words"}.
static func more(tid: int, trade: String, near := {}) -> Dictionary:
	var ids := [tid]
	var most := 0
	var out := {"n": 0, "why": "", "words": ""}
	for m in makes(trade, near, tid):
		var key := str(m[0])
		var per := maxf(1.0, _per(key, tid, float(m[1])))
		var food := Records.is_food(key)
		var good := "food" if food else key
		var r: Dictionary = _once("row %s %s" % [ids, good], func() -> Dictionary: return ProdFacts.rows(ids, [good])[0])
		if bool(r.barred):
			out.why = "barred"
			continue
		var gap := 0.0
		if food:                                                  # (any food would do, and who has begun with another one counts too)
			gap = float(r.short)
			for g in NewTime.foods():
				var B := begun(ids, str(g))
				gap -= float(B.n) * _per(str(g), tid) if not B.is_empty() else 0.0
		else:
			gap = float(r.missed) if float(r.short) > 0.0 else 0.0
			if float(r.asked) <= 0.0:                                # (for building, for a workshop, to be sent away: what goes in a week, less what is made and what lies there)
				gap = (ProdFacts.a_day(ids, key, "taken", 7) - ProdFacts.a_day(ids, key, "made", 7)) * 7.0 - float(r.store)
				gap = maxf(0.0, gap / 7.0) + _waited_for(ids, key)
			gap -= float(begun(ids, key).get("n", 0)) * per
		var S := idle(ids, key)
		if not S.is_empty() and float(S.n) * per >= gap:          # (if those who are there could work, it would be enough)
			if str(out.why) == "":
				out.why = "idle"
				out.words = str(S.why)
			continue
		most = maxi(most, ceili(maxf(0.0, gap - float(S.get("n", 0)) * per) / per))
	return out if most <= 0 else {"n": most, "why": "", "words": ""}


## What one family brings in a day: as those who are at it here did on the last day, else as the trade says.
static func _per(key: String, tid: int, other := -1.0) -> float:
	var fams := 0
	var amount := 0
	for g in Records.latest_who([tid], key, "makers"):
		fams += int(g.n)
		amount += int(g.amount)
	var B := begun([tid], key)
	fams -= int(B.get("among", 0))   # (they had made nothing yet)
	if fams > 0 and amount > 0:
		return float(amount) / float(fams)
	if other >= 0.0:
		return other
	for m in makes(ProdFacts.trade_of(key), {}, tid):
		if str(m[0]) == key:
			return float(m[1])
	return 0.0


## So much of it the families would use up a day that stand idle for want of it.
static func _waited_for(ids: Array, key: String) -> float:
	var n := 0.0
	for w in Records.latest_idle(ids):
		if str(w.get("input", "")) == key and not bool(w.get("soft", false)):
			var U := uses(ProdFacts.trade_of(str(w.get("key", w.get("good", "")))))
			n += float(w.get("n", 1)) * (float(U[0][1]) if not U.is_empty() else 1.0)
	return n
