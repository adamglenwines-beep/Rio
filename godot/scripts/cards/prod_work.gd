class_name ProdWork
extends RefCounted
## NUM1 (31 Dec 2026): who works at a good now, for the Production screen, the chain and "Change work": who has only just begun (and when that shows), who stands idle and why, what one family makes and uses,
## and how many more families the town could use (the same number as "Add 3 potter families" on the Production screen). Reads the records and what the finder of the first cause looks at (FixFacts.facts); changes nothing, draws nothing, and runs only when a screen asks.

const NOT_HOUSES := ["service", "route", "waits", "market", "outpost", "trade"]      # (what stands in a day's list of the idle besides houses: how its id begins)


# ---------------------------------------------------------------- who has just begun

## How many families of this house were at this good on that day: those that worked, rested or stood idle.
static func _then(e: Dictionary, id: String, key: String) -> int:
	var n := 0
	for side in ["makers", "idle"]:
		var most := 0
		for m in e.get(side, []):
			if str(m.get("id", "")) == id and Records._same(str(m.get("key", m.get("good", ""))), key):
				most = maxi(most, maxi(int(m.get("n", 0)), int(m.get("of", 0))))
		n += most
	return n


## Families that took this work up (or moved in where it is done) and whose work does not show in the numbers yet: {"n", "left": in how many sunrises it shows}. {} = none.
## Measured: what goes to the stalls the same day (firewood, food) shows at the next sunrise; what goes into the town's stock (pots, clothing, stone) is made at the next sunrise and written down at the one after.
static func begun(ids: Array, key: String, house := "") -> Dictionary:
	if not FixFacts.facts.is_valid() or key == "food":
		return {}
	var slow := Records.is_stored(key)
	var n := 0
	var left := 0
	for tid in ids:
		var days: Array = Records.days.get(int(tid), [])
		if days.is_empty():
			continue
		var C: Dictionary = FixFacts.facts.call(int(tid))
		var seen := {}
		for m in C.get("work", {}).get("makers", []):
			var id := str(m.get("id", ""))
			if seen.has(id) or house != "" and id != house or not C.houses.has(id) or int(m.get("n", 0)) <= 0 or not Records._same(key_of(m), key):
				continue
			seen[id] = true
			var now := (C.fams as Array).filter(func(fam): return str(fam.house) == id).size()
			var was := _then(days[-1], id, key)
			var before := _then(days[-2], id, key) if days.size() > 1 else 0
			if now > was:
				n += now - was
				left = maxi(left, 2 if slow else 1)
			elif slow and was > before:
				n += was - before
				left = maxi(left, 1)
	return {} if n <= 0 else {"n": n, "left": left}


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
		if bool(w.get("soft", false)) and not why in ["enough", "store_full", "winter", "growing"]:      # (they work, but bring less)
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
		n += (FixFacts.facts.call(int(tid)).services as Array).filter(func(s): return str(s.kind) == kind and not bool(s.site)).size()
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
	var C: Dictionary = FixFacts.facts.call(tid)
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
		var r: Dictionary = ProdFacts.rows(ids, ["food" if food else key])[0]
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
	if int(B.get("left", 0)) == 1 and Records.is_stored(key):   # (they stand among them, but had made nothing)
		fams -= int(B.n)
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
