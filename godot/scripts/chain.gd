class_name Chain
extends RefCounted
## v1.170: one resource chain in numbers, for the chain screen (chain_ui.gd draws it). Rules and
## reading only: nothing is drawn here. Everything comes from the towns' latest day in the
## production records (records.gd), the works and trades data, and the day's carrying tally.
##
## v1.171: every place a good goes is drawn. build() answers:
## {"good", "name", "day",
##  "rows": [{"key", "name", "who", "n", "made", "made_ok",          # one row per good: the inputs first, the good itself last
##            "recipe", "can", "why",                                 # only when a works or workshop makes it ("" / 0 otherwise)
##            "stop": {} or {"name", "what", "held", "in", "in_ok", "carried": is the way in a carried trip?},
##            "ends": [{"kind": "works" / "market" / "place" / "lost", "name", "label", "amount", "ok",
##                      "supply", "demand", "short"}]}],             # the last three on a market end only
##  "carriers": {} or {"porters": [busy, all], "mules": [..], "carts": [..], "cart_note", "lost": {name: n}, "waiting": n}}


static func _one(ids: Array, key: String, what: String) -> int:
	var v: Array = Records.series(ids, key, what, 1).values
	return int(v[0]) if not v.is_empty() else 0


static func title(key: String) -> String:
	var n := Records.name_of(key).replace(" (placeholder)", "")
	return n.left(1).to_upper() + n.substr(1)


## What makes this good out of other goods: {} if it is made from nothing (fish), else
## {"kind", "name", "inputs": {good: {"n": taken a day, "spare": from the day's catch?}}, "makes", "works", "used_reason"}.
static func recipe(good: String) -> Dictionary:
	Works.ready()
	Trades.ready()
	for kind in Works.cfg.works:
		var W: Dictionary = Works.cfg.works[kind]
		if (W.makes as Dictionary).has(good):
			var inputs := {}
			for g in W.get("takes_spare", {}):
				inputs[g] = {"n": int(W.takes_spare[g]), "spare": true}
			for g in W.get("takes", {}):
				inputs[g] = {"n": int(W.takes[g]), "spare": false}
			return {"kind": kind, "name": str(W.name), "inputs": inputs, "makes": int(W.makes[good]), "works": true, "used_reason": str(W.used_reason)}
	for kind in Trades.cfg.trades:
		if not (Trades.cfg.trades[kind] is Dictionary):
			continue
		var T: Dictionary = Trades.cfg.trades[kind]
		if str(T.get("good", "")) == good and T.has("uses"):
			return {"kind": kind, "name": str(T.name).replace(" (placeholder)", ""), "inputs": {str(T.uses.good): {"n": int(T.uses.each), "spare": false}},
				"makes": int(T.get("feeds", 0)), "works": false, "used_reason": "workshops"}
	return {}


## Families supplied with this good on the last day (a stored good: families whose need it meets was met).
static func supplied(ids: Array, key: String) -> int:
	var by := Records.latest_by(ids, key)
	Trades.ready()
	var G: Dictionary = Trades.cfg.goods.get(key, {}) if Trades.cfg.goods.get(key, {}) is Dictionary else {}
	if bool(G.get("kept", false)):                          # S4: sold from the town's stock, in pieces; one piece may serve several families
		return int(by.get("bought", 0)) * int(G.get("serves", 1))
	if Records.is_stored(key):
		return _one(ids, key, "got")
	return int(by.get("eaten", 0)) + int(by.get("bought", 0))


## Did every family that wants what this good gives get it on the last day? (Several goods can meet
## one need: fish, bread and shellfish are all food. So "enough" is judged by the need, not the good.)
static func need_met(ids: Array, key: String) -> bool:
	return _one(ids, key, "got") >= _one(ids, key, "wanted")


## Who makes a good and how much came on the last day.
static func source(ids: Array, key: String) -> Dictionary:
	var W: Dictionary = GameUI.cfg.chain.words
	var by := Records.latest_by(ids, key)
	var made := _one(ids, key, "made")
	var came := _one(ids, key, "in") - int(by.get("kept_in", 0))
	var fams := 0
	var who := ""
	for m in Records.latest_who(ids, key, "makers"):
		if int(m.n) > 0:
			fams += int(m.n)
			who = str(W.families) % title(str(m.job)) if who == "" else who
		elif who == "":
			who = str(m.job)
	var n := fams
	if who == "" and came > 0:
		who = str(W.ship) if int(by.get("ship_in", 0)) > 0 else str(W.boats)
		n = 1
	elif who == "":
		who = str(W.nobody)
	elif fams == 0:
		n = 1
	return {"key": key, "name": title(key), "who": who, "n": n, "made": made + maxi(0, came), "made_ok": true, "store": {}, "side": {}, "to": "market",
		"label": str(W.transport), "carried": 0, "carried_ok": true}


## The day's carrying over these towns: who was busy, and what did not get carried.
static func carriers(field, ids: Array) -> Dictionary:
	Carrying.ready()
	if field == null or not Carrying.on:
		return {}
	var sum := {"porters": 0, "mules": 0, "carts": 0, "porter": 0.0, "mule": 0.0, "cart": 0.0, "by_cart": 0, "cart_blocked": 0, "waiting": 0}
	var any := false
	for tid in ids:
		var t: Dictionary = field.carry_tally(int(tid))
		if t.is_empty():
			continue
		any = true
		for k in sum:
			sum[k] = sum[k] + (float(t.get(k, 0.0)) if sum[k] is float else int(t.get(k, 0)))
	if not any:
		return {}
	var busy := func(all: int, left: float, each: float) -> int:
		return clampi(int(ceil((float(all) * each - left) / maxf(1.0, each) - 0.001)), 0, all)
	var W: Dictionary = GameUI.cfg.chain.words
	return {"porters": [busy.call(int(sum.porters), float(sum.porter), float(Carrying.cfg.porter_work)), int(sum.porters)],
		"mules": [busy.call(int(sum.mules), float(sum.mule), float(Carrying.cfg.mule_work)), int(sum.mules)],
		"carts": [busy.call(int(sum.carts), float(sum.cart), float(Carrying.cfg.cart_work)), int(sum.carts)],
		"cart_note": str(W.cart_steps) if int(sum.carts) > 0 and int(sum.by_cart) == 0 and int(sum.cart_blocked) > 0 else "",
		"waiting": int(sum.waiting), "lost": {}}


static func _waited(field, ids: Array, key: String) -> int:
	var n := 0
	if field == null:
		return n
	for tid in ids:
		n += int((field.carry_tally(int(tid)) as Dictionary).get("goods", {}).get(key, {}).get("waited", 0))
	return n


## v1.171: every works and workshop that takes this good: [{"kind", "name", "reason", "per", "spare", "works", "makes"}].
static func users_of(key: String) -> Array:
	Works.ready()
	Trades.ready()
	var out := []
	for kind in Works.cfg.works:
		var W: Dictionary = Works.cfg.works[kind]
		for part in ["takes_spare", "takes"]:
			for g in W.get(part, {}):
				if (str(g) if Records.is_stored(str(g)) else Records.day_key(str(g))) == key:
					out.append({"kind": kind, "name": str(W.name), "reason": str(W.used_reason), "per": int(W[part][g]), "spare": part == "takes_spare", "works": true, "makes": str((W.makes as Dictionary).keys()[0])})
	for kind in Trades.cfg.trades:
		if not (Trades.cfg.trades[kind] is Dictionary):
			continue
		var T: Dictionary = Trades.cfg.trades[kind]
		if T.has("uses") and str(T.uses.good) == key:
			out.append({"kind": kind, "name": str(T.name).replace(" (placeholder)", "").replace(" family", ""), "reason": "workshops", "per": int(T.uses.each), "spare": false, "works": false, "makes": str(T.get("good", ""))})
	return out


## How many of a works (buildings) or a workshop trade (families, idle ones too) these towns have, and why one stopped.
static func count_of(ids: Array, U: Dictionary) -> Dictionary:
	var n := 0
	var why := ""
	if bool(U.works):
		for tid in ids:
			var wl: Dictionary = Towns.book(int(tid)).get("works_last", {}).get(str(U.kind), {})
			n += int(wl.get("n", 0))
			if str(wl.get("why", "")) != "":
				why = str(wl.why)
	else:
		var made := str(U.makes)
		for m in Records.latest_who(ids, made, "makers"):
			n += int(m.n)
		for w in Records.latest_idle_for(ids, made):
			if str(w.get("key", w.get("good", ""))) == made and not bool(w.get("soft", false)):
				why = Records.idle_words(w)
				n += int(w.get("n", 0)) if str(w.get("reason", "")) == "no_input" else 0
	return {"n": n, "why": why.left(1).to_upper() + why.substr(1)}


## v1.171: the store houses that took this day good today (they pass it on to the stalls): {} or the stop.
static func store_stop(field, ids: Array, key: String) -> Dictionary:
	if field == null or Records.is_stored(key):
		return {}
	var n := 0
	var got := 0
	var held := 0
	var wasted := 0
	for tid in ids:
		var work: Dictionary = field.trade_by.get(int(tid), {})
		for good in work.get("goods", {}):
			if Records.day_key(str(good)) != key:
				continue
			wasted += int(work.goods[good].get("no_stall", 0))
			for st in work.get("stores", []):
				var have := int((st.get("stock", {}) as Dictionary).get(good, 0))
				if have <= 0:
					continue
				n += 1
				got += have
				held += int((st.get("held", {}) as Dictionary).get(good, 0)) if (st.get("passed", {}) as Dictionary).has(good) else have
	if n == 0:
		return {}
	var W: Dictionary = GameUI.cfg.chain.words
	return {"name": "%s x %d" % [str(W.store_house), n], "what": str(W.waiting_here), "held": held, "in": got, "in_ok": wasted == 0, "carried": true}


## v1.171: one good's row: who makes it, where it waits, and every place it went on the last day.
static func row(field, ids: Array, key: String) -> Dictionary:
	var W: Dictionary = GameUI.cfg.chain.words
	var by := Records.latest_by(ids, key)
	var r := source(ids, key)
	r.erase("store")
	r.erase("side")
	r.erase("to")
	r.erase("label")
	r.erase("carried")
	r.erase("carried_ok")
	r["recipe"] = ""
	r["can"] = 0
	r["why"] = ""
	r["made_ok"] = need_met(ids, key)
	var R := recipe(key)
	if not R.is_empty():                                    # a works or a workshop makes it
		var c := count_of(ids, {"works": bool(R.works), "kind": str(R.kind), "makes": key})
		var parts := PackedStringArray()
		for g in R.inputs:
			parts.append("%d %s" % [int(R.inputs[g].n), Records.name_of(Records.day_key(g) if not Records.is_stored(g) else g).replace(" (placeholder)", "")])
		var nm := Records.name_of(key).replace(" (placeholder)", "")
		r.recipe = (str(W.recipe) % [" + ".join(parts), int(R.makes), nm]) if bool(R.works) else (str(W.recipe_families) % [" + ".join(parts), nm, int(R.makes)])
		r.can = int(c.n) * int(R.makes)
		r.why = str(c.why)
		if bool(R.works):
			r.who = str(R.name).left(1).to_upper() + str(R.name).substr(1)
			r.n = int(c.n)
		r.made_ok = need_met(ids, key) and (str(c.why) == "" or int(r.made) > 0)
	# where it waits
	var stop := store_stop(field, ids, key)
	if stop.is_empty() and Records.is_stored(key) and key != "coin":
		stop = {"name": str(W.store), "what": str(W.in_storage) % r.name, "held": _one(ids, key, "stock"), "in": int(r.made), "in_ok": true, "carried": false}
	r["stop"] = stop
	# where it goes
	var ends := []
	var done := {"bought": true}
	for U in users_of(key):
		if done.has(str(U.reason)) and not bool(U.works):     # several workshops share the reason "workshops": one end
			continue
		var c := count_of(ids, U)
		var amount := int(by.get(str(U.reason), 0))
		done[str(U.reason)] = true
		if int(c.n) <= 0 and amount <= 0:
			continue
		var asks := int(c.n) * int(U.per)
		ends.append({"kind": "works", "name": "%s x %d" % [str(U.name).left(1).to_upper() + str(U.name).substr(1), int(c.n)],
			"label": str(W.set_aside) if bool(U.spare) else (str(W.from_stock) if Records.is_stored(key) else str(W.transport)), "amount": amount, "ok": amount >= asks})
		if amount < asks:
			r.made_ok = false
	var wanted := _one(ids, key, "wanted")
	var gone := 0
	for reason in ["spoiled", "unsold", "heap_full"]:
		gone += int(by.get(reason, 0))
	Trades.ready()
	var G: Dictionary = Trades.cfg.goods.get(key, {}) if Trades.cfg.goods.get(key, {}) is Dictionary else {}
	var sold := int(by.get("bought", 0)) * (int(G.get("serves", 1)) if bool(G.get("kept", false)) else 1)
	if (wanted > 0 or sold > 0) and (not Records.is_stored(key) or bool(G.get("kept", false))):
		var eaten := int(by.get("eaten", 0))
		ends.append({"kind": "market", "name": str(W.market), "label": str(W.transport), "amount": sold,
			"ok": _waited(field, ids, key) == 0 and (gone == 0 or Records.is_stored(key)) and not (bool(stop.get("carried", false)) and int(stop.get("held", 0)) > 0),
			"supply": sold, "demand": maxi(0, wanted - eaten), "short": not need_met(ids, key), "good": r.name})
	for reason in GameUI.cfg.chain.ends:
		if reason == "about" or done.has(reason) or int(by.get(reason, 0)) <= 0:
			continue
		var E: Dictionary = GameUI.cfg.chain.ends[reason]
		ends.append({"kind": "lost" if str(Records.cfg.reasons[reason].side) == "lost" else "place", "name": str(E.name), "label": str(E.label), "amount": int(by[reason]),
			"ok": str(Records.cfg.reasons[reason].side) != "lost"})
	r["ends"] = ends
	r["lost"] = gone if not Records.is_stored(key) else 0
	return r


static func build(field, ids: Array, good: String) -> Dictionary:
	GameUI.ready()
	Records.ready()
	var out := {"good": good, "name": title(good), "day": Records.today, "rows": [], "carriers": carriers(field, ids)}
	var lost := {}
	var R := recipe(good)
	for g in R.get("inputs", {}):                           # the inputs first
		out.rows.append(row(field, ids, str(g) if Records.is_stored(str(g)) else Records.day_key(str(g))))
	out.rows.append(row(field, ids, good))
	for r in out.rows:
		if int(r.lost) > 0:
			lost[r.name] = int(r.lost)
	if not (out.carriers as Dictionary).is_empty():
		out.carriers.lost = lost
	return out
