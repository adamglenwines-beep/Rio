class_name Chain
extends RefCounted
## v1.170: one resource chain in numbers, for the chain screen (chain_ui.gd draws it). Rules and
## reading only: nothing is drawn here. Everything comes from the towns' latest day in the
## production records (records.gd), the works and trades data, and the day's carrying tally.
##
## build() answers:
## {"good", "name", "day",
##  "sources": [{"key", "name", "who", "n", "made", "made_ok", "label", "carried", "carried_ok",
##               "store": {} or {"held": n}, "side": {} or {"carried", "ok"}, "to": "works" / "market"}],
##  "works": {} or {"name", "n", "recipe", "can", "why", "good_name", "made", "made_ok"},
##  "out": {} or {"carried", "ok"},                 # from the works' good to the market
##  "market": [{"name", "supply", "demand", "short"}],   # short = families went without what the good gives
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


static func build(field, ids: Array, good: String) -> Dictionary:
	GameUI.ready()
	Records.ready()
	var W: Dictionary = GameUI.cfg.chain.words
	var out := {"good": good, "name": title(good), "day": Records.today, "sources": [], "works": {}, "out": {}, "market": [], "carriers": carriers(field, ids)}
	var lost := {}
	var R := recipe(good)
	var last := source(ids, good)
	var wanted := _one(ids, good, "wanted")
	if R.is_empty():                                        # made from nothing: the makers, then the market
		last.carried = supplied(ids, good)
		var gone := 0 if Records.is_stored(good) else _one(ids, good, "lost")
		last.carried_ok = gone == 0 and _waited(field, ids, good) == 0
		last.made_ok = need_met(ids, good)
		if Records.is_stored(good):
			last.store = {"held": _one(ids, good, "stock")}
		if gone > 0:
			lost[last.name] = gone
		out.sources.append(last)
	else:
		var n := 0
		var why := ""
		if bool(R.works):
			for tid in ids:
				var wl: Dictionary = Towns.book(int(tid)).get("works_last", {}).get(str(R.kind), {})
				n += int(wl.get("n", 0))
				if str(wl.get("why", "")) != "":
					why = str(wl.why)
		else:
			for m in Records.latest_who(ids, good, "makers"):
				n += int(m.n)
			for w in Records.latest_idle_for(ids, good):
				if str(w.get("key", w.get("good", ""))) == good and not bool(w.get("soft", false)):
					why = Records.idle_words(w)
					n += int(w.get("n", 0)) if str(w.get("reason", "")) == "no_input" else 0
		var parts := PackedStringArray()
		for g in R.inputs:
			parts.append("%d %s" % [int(R.inputs[g].n), Records.name_of(Records.day_key(g) if not Records.is_stored(g) else g).replace(" (placeholder)", "")])
		var can := n * int(R.makes)
		out.works = {"name": title(str(R.name)) if not bool(R.works) else str(R.name).left(1).to_upper() + str(R.name).substr(1), "n": n,
			"recipe": (str(W.recipe) % [" + ".join(parts), int(R.makes), Records.name_of(good).replace(" (placeholder)", "")]) if bool(R.works) else (str(W.recipe_families) % [" + ".join(parts), Records.name_of(good).replace(" (placeholder)", ""), int(R.makes)]),
			"can": can, "why": why.left(1).to_upper() + why.substr(1), "good_name": last.name, "made": int(last.made),
			"made_ok": need_met(ids, good) and (why == "" or int(last.made) > 0)}
		for g in R.inputs:
			var key := str(g) if Records.is_stored(str(g)) else Records.day_key(str(g))
			var s := source(ids, key)
			var asks := n * int(R.inputs[g].n)
			s.to = "works"
			s.label = str(W.set_aside) if bool(R.inputs[g].spare) else str(W.from_stock)
			s.carried = int(Records.latest_by(ids, key).get(str(R.used_reason), 0))
			s.carried_ok = int(s.carried) >= asks
			var also := _one(ids, key, "wanted")
			s.made_ok = int(s.carried) >= asks and need_met(ids, key)
			if Records.is_stored(key):
				s.store = {"held": _one(ids, key, "stock")}
				s.made_ok = int(s.carried) >= asks or int(s.store.held) >= asks
			elif also > 0:                                       # families want this input too: the market competes for it
				var gone := _one(ids, key, "lost")
				s.side = {"carried": supplied(ids, key), "ok": gone == 0 and _waited(field, ids, key) == 0}
				out.market.append({"name": s.name, "supply": supplied(ids, key), "demand": also, "short": not need_met(ids, key)})
				if gone > 0:
					lost[s.name] = gone
			out.sources.append(s)
		out.out = {"carried": supplied(ids, good), "ok": _waited(field, ids, good) == 0}
	if wanted > 0:
		out.market.append({"name": last.name, "supply": supplied(ids, good), "demand": wanted, "short": not need_met(ids, good)})
	if not (out.carriers as Dictionary).is_empty():
		out.carriers.lost = lost
	return out
