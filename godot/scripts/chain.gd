class_name Chain
extends RefCounted
## One resource chain in numbers, for the chain screen (chain_ui.gd draws it, after Adam's locked template).
## Rules and reading only: nothing is drawn here. v1.172: every figure is the average per day over a span of
## days (1 = the last day), read from the towns' production records (records.gd). From v1.172 each day's entry
## also keeps the store houses and the carrying of that day (stores_today, carry_today); older days have none.
##
## build() answers:
## {"good", "name", "day", "days": how many days the figures cover,
##  "sources": [{"key", "name", "who", "n", "made", "made_ok", "label", "carried", "carried_ok",
##               "stock": {} or {"held"},                              # a stored good waits in the town's stock
##               "store": {} or {"n", "in", "in_ok", "held"},          # store houses on a day good's way to the market
##               "side": {} or {"carried", "ok"},                      # families want it too: its own way to the market
##               "also": words, "to": "works" / "market"}],
##  "works": {} or {"name", "n", "recipe", "can", "why", "good_name", "made", "made_ok", "also"},
##  "out": {} or {"carried", "ok"},                                    # from the works' good to the market
##  "market": [{"name", "supply", "demand", "short"}],                 # short = families went without what the good gives
##  "carriers": {} or {"porters": [busy, all], "mules": [..], "carts": [..], "cart_note", "lost": {name: n}, "waiting": n}}


static func title(key: String) -> String:
	var n := Records.name_of(key).replace(" (placeholder)", "")
	return n.left(1).to_upper() + n.substr(1)


## A number for the screen: whole when it is whole, else one decimal.
static func num(v: float) -> String:
	return str(roundi(v)) if absf(v - round(v)) < 0.05 else "%.1f" % v


## The average per day of one column or reason of a good over the last `days` days.
static func avg(ids: Array, key: String, what: String, days: int) -> float:
	var v: Array = Records.series(ids, key, what, days).values
	if v.is_empty():
		return 0.0
	var sum := 0.0
	for x in v:
		sum += float(x)
	return sum / float(v.size())


## How many days the span really covers for these towns.
static func covered(ids: Array, key: String, days: int) -> int:
	return maxi(1, (Records.series(ids, key, "made", days).values as Array).size())


## What makes this good out of other goods: {} if it is made from nothing (fish), else
## {"kind", "name", "inputs": {good: {"n": taken a day, "spare": from the day's catch?}}, "makes", "works", "used_reason"}.
static func recipe(good: String) -> Dictionary:
	Works.ready()
	Trades.ready()
	for kind in Works.cfg.works:
		var W: Dictionary = Works.cfg.works[kind]
		if (W.makes as Dictionary).has(good):
			var inputs := {}
			var times := 1
			if W.has("takes_live"):                                 # O7: the leftovers, at most so many a day (the first of its foods stands for all)
				inputs[W.takes_live.goods[0]] = {"n": int(W.takes_live.most), "spare": true}
				times = int(W.takes_live.most) / int(W.takes_live.each_salt)
			for g in W.get("takes", {}):
				inputs[g] = {"n": int(W.takes[g]) * times, "spare": false}
			return {"kind": kind, "name": str(W.name), "inputs": inputs, "makes": int(W.makes[good]) * times, "works": true, "used_reason": str(W.used_reason)}
	for kind in Trades.cfg.trades:
		if not (Trades.cfg.trades[kind] is Dictionary):
			continue
		var T: Dictionary = Trades.cfg.trades[kind]
		if str(T.get("good", "")) == good and T.has("uses"):
			return {"kind": kind, "name": str(T.name).replace(" (placeholder)", ""), "inputs": {str(T.uses.good): {"n": int(T.uses.each), "spare": false}},
				"makes": int(T.get("feeds", 0)), "works": false, "used_reason": "workshops"}
	return {}


## Every works that takes this good: [{"name", "reason"}] (for the "Also" line of a good's own chain).
static func users_of(key: String) -> Array:
	Works.ready()
	var out := []
	for kind in Works.cfg.works:
		var W: Dictionary = Works.cfg.works[kind]
		for part in [W.get("takes_live", {}).get("goods", []), W.get("takes", {})]:
			for g in part:
				if (str(g) if Records.is_stored(str(g)) else Records.day_key(str(g))) == key:
					out.append({"name": str(W.name), "reason": str(W.used_reason)})
	return out


static func _kept(key: String) -> Dictionary:
	Trades.ready()
	var G = Trades.cfg.goods.get(key, {})
	return G if G is Dictionary and bool(G.get("kept", false)) else {}


## Families a day who bought this good (a kept good is sold from the stock in pieces; one piece may serve several).
static func sold(ids: Array, key: String, days: int) -> float:
	var K := _kept(key)
	return avg(ids, key, "bought", days) * (float(K.get("serves", 1)) if not K.is_empty() else 1.0)


## Did every family that wants what this good gives get it over the span? (Several goods can meet one need:
## fish, bread and shellfish are all food. So "enough" is judged by the need, not the good.)
static func need_met(ids: Array, key: String, days: int) -> bool:
	return avg(ids, key, "got", days) + 0.001 >= avg(ids, key, "wanted", days)


## Who makes a good (on the last day) and how much came a day over the span.
static func source(ids: Array, key: String, days: int) -> Dictionary:
	var W: Dictionary = GameUI.cfg.chain.words
	var made := maxf(0.0, avg(ids, key, "made", days) - avg(ids, key, "eaten", days))   # F1 (v1.211): only what is left over once the makers' own families have had theirs
	var came := avg(ids, key, "in", days) - avg(ids, key, "kept_in", days)
	var fams := 0
	var who := ""
	for m in Records.latest_who(ids, key, "makers"):
		if int(m.n) > 0:
			fams += int(m.n)
			who = str(W.families) % title(str(m.job)) if who == "" else who
		elif who == "":
			who = str(m.job)
	var n := fams
	if who == "" and came > 0.0:
		who = str(W.ship) if avg(ids, key, "ship_in", days) > 0.0 else str(W.boats)
		n = 1
	elif who == "":
		who = str(W.nobody)
	elif fams == 0:
		n = 1
	return {"key": key, "name": title(key), "who": who, "n": n, "made": made + maxf(0.0, came), "made_ok": true, "stock": {}, "store": {}, "side": {}, "to": "market",
		"label": str(W.transport), "carried": 0.0, "carried_ok": true, "also": ""}


# ---- what each day keeps for the chain screen (v1.172) ----

## The store houses that took each day good today in one town: {key: {"n", "in", "held", "wasted"}}.
static func stores_today(field, tid: int) -> Dictionary:
	var out := {}
	if field == null:
		return out
	var work: Dictionary = field.trade_by.get(tid, {})
	for good in work.get("goods", {}):
		var key := Records.day_key(str(good))
		if Records.is_stored(key):
			continue
		var e := {"n": 0, "in": 0, "held": 0, "wasted": int(work.goods[good].get("no_stall", 0))}
		for st in work.get("stores", []):
			var have := int((st.get("stock", {}) as Dictionary).get(good, 0))
			if have <= 0:
				continue
			e.n += 1
			e.in += have
			e.held += int((st.get("held", {}) as Dictionary).get(good, 0)) if (st.get("passed", {}) as Dictionary).has(good) else have
		if int(e.n) > 0 or int(e.wasted) > 0:
			out[key] = e
	return out


## One town's carrying today: {} when carrying is free, else who there was, how many were busy and what waited.
static func carry_today(field, tid: int) -> Dictionary:
	Carrying.ready()
	if field == null or not Carrying.on:
		return {}
	var t: Dictionary = field.carry_tally(tid)
	if t.is_empty():
		return {}
	var busy := func(all: int, left: float, each: float) -> int:
		return clampi(int(ceil((float(all) * each - left) / maxf(1.0, each) - 0.001)), 0, all)
	var waited := {}
	for g in t.get("goods", {}):
		if int(t.goods[g].get("waited", 0)) > 0:
			waited[Records.day_key(str(g)) if not Records.is_stored(str(g)) else str(g)] = int(t.goods[g].waited)
	return {"porters": int(t.get("porters", 0)), "mules": int(t.get("mules", 0)), "carts": int(t.get("carts", 0)),
		"busy_porters": busy.call(int(t.get("porters", 0)), float(t.get("porter", 0.0)), float(Carrying.cfg.porter_work)),
		"busy_mules": busy.call(int(t.get("mules", 0)), float(t.get("mule", 0.0)) + Carrying.locked_left(t), float(Carrying.cfg.mule_work)),   # locked mules count (mules plan C1)
		"busy_carts": busy.call(int(t.get("carts", 0)), float(t.get("cart", 0.0)), float(Carrying.cfg.cart_work)),
		"by_cart": int(t.get("by_cart", 0)), "cart_blocked": int(t.get("cart_blocked", 0)), "waiting": int(t.get("waiting", 0)), "waited": waited}


## The entries of the last `days` days of these towns that carry `what` ("stores" / "carry"): [[town, entry]].
## If none does (days from before v1.172), today's is read from the game as it stands.
static func _kept_days(field, ids: Array, days: int, what: String) -> Array:
	var newest := 0
	for tid in ids:
		for e in Records.days.get(tid, []):
			newest = maxi(newest, int(e.day))
	var out := []
	for tid in ids:
		for e in Records.days.get(tid, []):
			if int(e.day) > newest - days and e.has(what):
				out.append([tid, e])
	if out.is_empty() and field != null:
		for tid in ids:
			out.append([tid, {"day": newest, "stores": stores_today(field, int(tid)), "carry": carry_today(field, int(tid))}])
	return out


## The store houses on a day good's way, averaged over the span: {} or {"n", "in", "in_ok", "held"}.
static func store(field, ids: Array, key: String, days: int) -> Dictionary:
	if Records.is_stored(key):
		return {}
	var got := 0.0
	var held := 0.0
	var wasted := 0
	var n := {}
	var seen := {}
	for te in _kept_days(field, ids, days, "stores"):
		seen[int(te[1].day)] = true
		var e: Dictionary = (te[1].stores as Dictionary).get(key, {})
		got += float(e.get("in", 0))
		held += float(e.get("held", 0))
		wasted += int(e.get("wasted", 0))
		n[te[0]] = int(e.get("n", 0))                         # the latest day's count stands
	var count := 0
	for tid in n:
		count += int(n[tid])
	if count == 0 or seen.is_empty():
		return {}
	return {"n": count, "in": got / float(seen.size()), "in_ok": wasted == 0, "held": held / float(seen.size())}


## The carrying over the span: who was busy on an average day, and what did not get carried.
static func carriers(field, ids: Array, days: int) -> Dictionary:
	Carrying.ready()
	if not Carrying.on:
		return {}
	var sum := {"busy_porters": 0.0, "busy_mules": 0.0, "busy_carts": 0.0, "by_cart": 0.0, "cart_blocked": 0.0, "waiting": 0.0}
	var all := {}
	var seen := {}
	for te in _kept_days(field, ids, days, "carry"):
		var c: Dictionary = te[1].carry
		if c.is_empty():
			continue
		seen[int(te[1].day)] = true
		for k in sum:
			sum[k] = float(sum[k]) + float(c.get(k, 0))
		all[te[0]] = c
	if seen.is_empty():
		return {}
	var d := float(seen.size())
	var tot := {"porters": 0, "mules": 0, "carts": 0}
	for tid in all:
		for k in tot:
			tot[k] = int(tot[k]) + int(all[tid].get(k, 0))
	var W: Dictionary = GameUI.cfg.chain.words
	return {"porters": [roundi(float(sum.busy_porters) / d), int(tot.porters)], "mules": [roundi(float(sum.busy_mules) / d), int(tot.mules)], "carts": [roundi(float(sum.busy_carts) / d), int(tot.carts)],
		"cart_note": str(W.cart_steps) if int(tot.carts) > 0 and float(sum.by_cart) == 0.0 and float(sum.cart_blocked) > 0.0 else "",
		"waiting": float(sum.waiting) / d, "lost": {}}


static func _waited(field, ids: Array, key: String, days: int) -> float:
	var n := 0.0
	for te in _kept_days(field, ids, days, "carry"):
		n += float((te[1].carry as Dictionary).get("waited", {}).get(key, 0))
	return n


## v1.172 (Adam's option A): the other places a good went, as one quiet line. `drawn` = reasons that have an arrow.
## F1 (v1.211): is this good made by a trade that feeds its own families quietly (trades.json own_quiet)?
static func quiet_own(key: String) -> bool:
	Trades.ready()
	if Trades.quiet_own_off:
		return false
	for t in Trades.cfg.trades:
		var T = Trades.cfg.trades[t]
		if T is Dictionary and str(T.get("good", "")) == key and bool(T.get("own_quiet", false)):
			return true
	return false


static func also(ids: Array, key: String, days: int, drawn: Array) -> String:
	var W: Dictionary = GameUI.cfg.chain.words
	var parts := PackedStringArray()
	for U in users_of(key):
		if not drawn.has(str(U.reason)) and avg(ids, key, str(U.reason), days) > 0.0:
			parts.append(str(W.also_works) % [num(avg(ids, key, str(U.reason), days)), str(U.name)])
			drawn = drawn + [str(U.reason)]
	for reason in GameUI.cfg.chain.also:
		if reason == "about" or drawn.has(reason):
			continue
		if reason == "eaten" and quiet_own(key):               # F1: the makers' own families are fed quietly; the screen does not speak of it
			continue
		var v := avg(ids, key, reason, days)
		if v > 0.0:
			parts.append(str(GameUI.cfg.chain.also[reason]) % num(v))
	return "" if parts.is_empty() else str(W.also) % ", ".join(parts)


static func build(field, ids: Array, good: String, days := 1) -> Dictionary:
	GameUI.ready()
	Records.ready()
	var W: Dictionary = GameUI.cfg.chain.words
	var out := {"good": good, "name": title(good), "day": Records.today, "days": mini(days, covered(ids, good, days)), "sources": [], "works": {}, "out": {}, "market": [], "carriers": carriers(field, ids, days)}
	var lost := {}
	var R := recipe(good)
	var last := source(ids, good, days)
	var wanted := avg(ids, good, "wanted", days)
	if R.is_empty():                                        # made from nothing: the makers, then the market
		var gone := 0.0 if Records.is_stored(good) else avg(ids, good, "lost", days)
		last.carried = sold(ids, good, days)
		last.store = store(field, ids, good, days)
		# (O5: what spoils on the stalls while every family had some was carried well enough)
		last.carried_ok = (gone == 0.0 or need_met(ids, good, days)) and _waited(field, ids, good, days) == 0.0 and float(last.store.get("held", 0.0)) == 0.0
		last.made_ok = need_met(ids, good, days)
		if Records.is_stored(good):
			last.stock = {"held": avg(ids, good, "stock", 1)}
		last.also = also(ids, good, days, ["bought"])
		if gone > 0.0:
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
		var nm := Records.name_of(good).replace(" (placeholder)", "")
		out.works = {"name": title(str(R.name)), "n": n,
			"recipe": (str(W.recipe) % [" + ".join(parts), int(R.makes), nm]) if bool(R.works) else (str(W.recipe_families) % [" + ".join(parts), nm, int(R.makes)]),
			"can": can, "why": why.left(1).to_upper() + why.substr(1), "good_name": last.name, "made": float(last.made),
			"made_ok": need_met(ids, good, days) and (why == "" or float(last.made) > 0.0), "also": also(ids, good, days, ["bought"])}
		var rows := []
		for g in R.inputs:
			var key := str(g) if Records.is_stored(str(g)) else Records.day_key(str(g))
			var s := source(ids, key, days)
			var asks := float(n * int(R.inputs[g].n))
			for o in R.inputs:                                      # O7: a works for what is left over asks for no more than there was
				if bool(R.inputs[o].spare):
					asks = minf(asks, (avg(ids, Records.day_key(str(o)), str(R.used_reason), days) + avg(ids, Records.day_key(str(o)), "spoiled", days)) * float(R.inputs[g].n) / float(R.inputs[o].n))
			s.to = "works"
			s.label = str(W.set_aside) if bool(R.inputs[g].spare) else (str(W.from_stock) if Records.is_stored(key) else str(W.transport))
			s.carried = avg(ids, key, str(R.used_reason), days)
			s.carried_ok = float(s.carried) + 0.001 >= asks
			var also_want := avg(ids, key, "wanted", days)
			s.made_ok = bool(s.carried_ok) and need_met(ids, key, days)
			var drawn := [str(R.used_reason)]
			if Records.is_stored(key):
				s.stock = {"held": avg(ids, key, "stock", 1)}
				s.made_ok = bool(s.carried_ok) or float(s.stock.held) >= asks
			elif also_want > 0.0:                                # families want this input too: the market competes for it
				var gone := avg(ids, key, "lost", days)
				s.store = store(field, ids, key, days)
				s.side = {"carried": sold(ids, key, days), "ok": (gone == 0.0 or need_met(ids, key, days)) and _waited(field, ids, key, days) == 0.0 and float(s.store.get("held", 0.0)) == 0.0}
				out.market.append({"name": s.name, "supply": sold(ids, key, days), "demand": maxf(0.0, also_want - avg(ids, key, "eaten", days)), "short": not need_met(ids, key, days)})
				drawn.append("bought")
				if gone > 0.0:
					lost[s.name] = gone
			s.also = also(ids, key, days, drawn)
			rows.append(s)
		rows.sort_custom(func(a, b): return (a.side as Dictionary).is_empty() and not (b.side as Dictionary).is_empty())   # the row with its own way to the market goes last, so that line crosses nothing
		out.sources = rows
		out.out = {"carried": sold(ids, good, days), "ok": _waited(field, ids, good, days) == 0.0}
	if wanted > 0.0:
		out.market.append({"name": last.name, "supply": sold(ids, good, days), "demand": maxf(0.0, wanted - avg(ids, good, "eaten", days)), "short": not need_met(ids, good, days)})
	if not (out.carriers as Dictionary).is_empty():
		out.carriers.lost = lost
	return out
