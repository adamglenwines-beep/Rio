class_name Records
extends RefCounted
## P1 (depth run): the production records. Rules only: this file draws nothing. Numbers and
## words are in data/records.json.
##
## Every rent day each town writes one entry: per good, how much was made, used, brought in,
## sent out and lost, and what is in stock; and the list of makers that stood idle, each with
## a reason. Stored goods (stone, wood, fibre) change at many moments in a day (a building
## bought, a boat unloading): each change is noted when it happens (`note`), and the day's
## entry adds the notes up (`close`). What the notes do not explain is kept as "other", so
## start + made + in - used - out - lost = stock always holds, and a test can demand that
## "other" is nothing. Day goods (fish...) are read from the day's work (Trades.work).

static var cfg := {}
static var on: bool:
	get:
		ready()
		return bool(cfg.on)
	set(v):
		ready()
		cfg.on = v

## {town id: [entry, ...]} oldest first. An entry is
## {"day": n, "goods": {key: {"made", "used", "in", "out", "lost", "stock", "start", "by": {reason: n}}},
##  "idle": [{"good", "reason", "n", "who", "at", "words"}]} (idle only on the latest few days).
static var days := {}
static var _open := {}          # {town id: {key: {reason: n}}}: notes since the town's last entry
static var today := 0            # the island's day number (every town's entry of one day carries the same)
static var _last := {}          # {town id: {key: stock at the last entry}}
static var foods_seen := {}     # live goods L1b: {food key: true} once any of the player's towns made it or brought it in (saved)

const SIDES := ["made", "used", "in", "out", "lost"]


static func ready() -> void:
	if cfg.is_empty():
		cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/records.json"))


static func reset() -> void:
	foods_seen = {}
	days = {}
	_open = {}
	_last = {}
	today = 0


## The key a day good is kept under: its own name, unless a stored good has that name too
## (the woodcutters' wood): then the need it meets ("fuel").
static func day_key(good: String) -> String:
	if Routes.stored(good):
		return str(Trades.cfg.goods[good].need)
	return good


## How a key reads in a panel.
static func name_of(key: String) -> String:
	ready()
	if cfg.names.has(key):
		return str(cfg.names[key])
	Trades.ready()
	if Trades.cfg.goods.has(key) and Trades.cfg.goods[key] is Dictionary and Trades.cfg.goods[key].has("name"):
		return str(Trades.cfg.goods[key].name)
	return key


## Is this key counted in pieces in a town's stock (or coin), not in families supplied?
static func is_stored(key: String) -> bool:
	return key == "coin" or Routes.stored(key)


## A stored good (or coin) of town `tid` changed by `n` (+ in, - out) for `reason` (a key of
## records.json "reasons"). Call it wherever a rule changes a stock.
static func note(tid: int, key: String, reason: String, n: int) -> void:
	if n == 0 or not on:
		return
	if not _open.has(tid):
		_open[tid] = {}
	if not _open[tid].has(key):
		_open[tid][key] = {}
	_open[tid][key][reason] = int(_open[tid][key].get(reason, 0)) + absi(n)


## The stock a town starts counting from (call when a town's book is opened or a game starts;
## without it the first entry takes its start from its own notes).
static func begin(tid: int, stock: Dictionary, purse: int) -> void:
	if not on:
		return
	_last[tid] = {"coin": purse}
	for g in stock:
		_last[tid][g] = int(stock[g])


static func _blank() -> Dictionary:
	return {"made": 0, "used": 0, "in": 0, "out": 0, "lost": 0, "stock": 0, "start": 0, "by": {}}


## A reason in words. N7: coin that goes to "homes" is what house upgrades cost (a new home costs goods, no coin).
static func why_words(reason: String, good := "") -> String:
	var R: Dictionary = cfg.reasons[reason]
	return str(R.get("coin_words", R.words)) if good == "coin" else str(R.words)


static func _add(e: Dictionary, reason: String, n: int) -> void:
	if n == 0:
		return
	e.by[reason] = int(e.by.get(reason, 0)) + n
	var side := str(cfg.reasons[reason].side)
	e[side] = int(e[side]) + n


## The end of town `tid`'s day number `day`: write its entry. `stock` = the town's stock now,
## `purse` its coin now, `work` = its day's work (Trades.work), `idle` = the idle makers found
## outside the trades (outposts, routes, building), `shipped` = {day good: families' worth the
## boats and the trade post took from what was left unsold}. Returns the entry ({} when off).
static func close(tid: int, day: int, stock: Dictionary, purse: int, work := {}, idle := [], shipped := {}) -> Dictionary:
	if not on:
		return {}
	ready()
	Trades.ready()
	var notes: Dictionary = _open.get(tid, {})
	var last: Dictionary = _last.get(tid, {})
	var entry := {"day": day, "goods": {}, "idle": []}
	var keys := {"coin": true}
	for g in stock:
		keys[g] = true
	for g in notes:
		keys[g] = true
	for g in last:
		keys[g] = true
	for key in keys:
		if not is_stored(key):
			continue
		var e := _blank()
		var now := purse if key == "coin" else int(stock.get(key, 0))
		for reason in notes.get(key, {}):
			_add(e, reason, int(notes[key][reason]))
		var net := int(e.made) + int(e.in) - int(e.used) - int(e.out) - int(e.lost)
		e.start = int(last[key]) if last.has(key) else now - net
		var odd := now - int(e.start) - net               # what no note explains
		if odd > 0:
			_add(e, "other_in", odd)
		elif odd < 0:
			_add(e, "other_out", -odd)
		e.stock = now
		entry.goods[key] = e
	# the day goods, from the day's work: made = caught + brought; used = at home + sold;
	# out = what the boats took of the rest; lost = the rest of the rest
	for good in work.get("goods", {}):
		if bool(Trades.cfg.goods.get(good, {}).get("kept", false)):   # S4: a good that keeps is in the stock and has its notes already
			continue
		var G: Dictionary = work.goods[good]
		var e := _blank()
		_add(e, "made", int(G.get("caught", 0)))
		_add(e, "route_in", int(G.get("brought", 0)) + int(G.get("brought_store", 0)))
		_add(e, "eaten", int(G.get("own", 0)))
		_add(e, "bought", int(G.get("sold", 0)))
		var rest := int(G.get("left", 0)) + int(G.get("no_stall", 0)) + int(G.get("in_store", 0))
		var gone := mini(rest, int(shipped.get(good, 0)))
		_add(e, "route_out", gone)
		var K: Dictionary = (work.get("kept", {}) as Dictionary).get(good, {})   # issue 19: kept for tomorrow, or spoiled
		_add(e, "kept_in", int(G.get("kept_in", 0)))
		var keep_out := mini(rest - gone, int(K.get("kept", 0)))
		_add(e, "kept_out", keep_out)
		_add(e, "spoiled", rest - gone - keep_out)
		if int(e.made) + int(e.in) + int(e.used) + int(e.out) + int(e.lost) > 0:
			entry.goods[day_key(good)] = e
	for w in work.get("why", []):                          # the trades' reasons speak of day goods
		var c: Dictionary = (w as Dictionary).duplicate()
		c["key"] = day_key(str(c.good)) if Trades.cfg.goods.has(str(c.good)) and not bool(c.get("stored", false)) else str(c.good)
		entry.idle.append(c)
	for w in idle:
		var c: Dictionary = (w as Dictionary).duplicate()
		c["key"] = str(c.get("key", c.good))
		entry.idle.append(c)
	for w in entry.idle:                                   # a good that only has a reason (nothing made, nothing used) is still listed
		var k := str(w.key)
		if not entry.goods.has(k) and not is_stored(k):
			entry.goods[k] = _blank()
	entry["makers"] = []                                   # P3: who made what, who used what (kept as long as the idle lists)
	entry["users"] = []
	for side in ["makers", "users"]:
		for m in work.get(side, []):
			var c: Dictionary = (m as Dictionary).duplicate()
			c["key"] = str(c.good) if bool(c.get("stored", false)) else day_key(str(c.good))
			entry[side].append(c)
	if not days.has(tid):
		days[tid] = []
	var list: Array = days[tid]
	list.append(entry)
	while list.size() > int(cfg.keep_days):
		list.pop_front()
	var old := list.size() - 1 - int(cfg.why_days)       # the idle lists are kept for the latest days only
	if old >= 0 and list[old].has("idle"):
		list[old].erase("idle")
		list[old].erase("makers")
		list[old].erase("users")
	note_seen(entry)
	_open[tid] = {}
	var keep := {}
	for key in entry.goods:
		if is_stored(key):
			keep[key] = int(entry.goods[key].stock)
	_last[tid] = keep
	return entry


## O5 (28 Dec 2026): the foods carried live: a day's entry takes what really became of each crate (LiveFish.close_day) in place of what the day's sum had expected.
## Not for salted fish (it is in the stock and has its notes), nor for a food no carrier touched (no stall sells it: then the sum is all there is).
## work = the day's sum (Trades.work): what a house makes that no carrier takes is added from there (_not_live).
static func live_day(entry: Dictionary, told: Dictionary, work := {}) -> void:
	if entry.is_empty():                                     # (the records are off)
		return
	if bool(told.whole):
		_not_live(told, work)
	entry["live"] = []                                       # the foods that were counted live that day
	for good in told.goods:
		var L: Dictionary = told.goods[good]
		if bool((Trades.cfg.goods.get(good, {}) as Dictionary).get("kept", false)):
			continue
		var key := day_key(str(good))
		entry.live.append(key)
		var was: Dictionary = entry.goods.get(key, _blank())
		var e := _blank()
		if bool(told.whole):
			for reason in L:
				_add(e, str(reason), int(L[reason]))
		else:                                                  # the count began in the middle of this day: only what spoiled and what is left is known
			for reason in ["made", "route_in", "ship_in", "eaten", "bought", "salting", "route_out"]:
				_add(e, reason, int((was.by as Dictionary).get(reason, 0)))
			_add(e, "spoiled", int(L.get("spoiled", 0)))
			_add(e, "kept_out", int(L.get("kept_out", 0)))
			var odd := int(e.used) + int(e.out) + int(e.lost) - int(e.made) - int(e.in)
			_add(e, "kept_in", maxi(0, odd))
			_add(e, "other_out", maxi(0, -odd))
		for k in ["wanted", "got"]:
			if was.has(k):
				e[k] = was[k]
			else:                                                # (every food meets the same need)
				for o in entry.goods:
					if is_food(str(o)) and entry.goods[o].has(k):
						e[k] = entry.goods[o][k]
						break
		entry.goods[key] = e
	note_seen(entry)


## O5: beside the crates that are carried, a house's food can go by the day's sum alone: sold at its own door (trades.json direct), or left at the house because no
## stall or store house is in reach (it spoils there, but for what its own families eat). That is made, bought and spoiled too.
static func _not_live(told: Dictionary, work: Dictionary) -> void:
	var add := func(good: String, reason: String, n: int) -> void:
		if n > 0:
			told.goods[good][reason] = int(told.goods[good].get(reason, 0)) + n
	for d in work.get("doors", []):
		if told.goods.has(str(d.good)) and not GoodsLive.has(GoodsLive.key_of(str(d.good))):   # (O11: these were bought crate by crate, at the door too)
			add.call(str(d.good), "made", int(d.stock))
			add.call(str(d.good), "bought", int(d.sold))
			add.call(str(d.good), "spoiled", int(d.stock) - int(d.sold))
	var trips := {}
	for tr in work.get("trips", []):
		trips["%s#%s" % [str(tr.id), GoodsLive.key_of(str(tr.good))]] = true
	for m in work.get("makers", []):
		var g := GoodsLive.key_of(str(m.good))
		var key := "%s#%s" % [str(m.id), g]
		if bool(m.get("stored", false)) or not told.goods.has(g) or trips.has(key) or (told.of as Dictionary).has(key) or (g == "fish" and (told.of as Dictionary).has(str(m.id))):
			continue
		var left := 0
		for w in work.get("why", []):
			if str(w.get("id", "")) == str(m.id) and GoodsLive.key_of(str(w.get("good", ""))) == g:
				left += int(w.get("left", 0))
		add.call(g, "made", int(m.n) + left)
		add.call(g, "eaten", int(m.n))
		add.call(g, "spoiled", left)


## Live goods L1b: the foods a day's entry shows were made, brought in or held are seen from now on.
static func note_seen(entry: Dictionary) -> void:
	Trades.ready()
	for key in entry.get("goods", {}):
		var e: Dictionary = entry.goods[key]
		if is_food(str(key)) and (int(e.get("made", 0)) > 0 or int(e.get("in", 0)) > 0 or int(e.get("stock", 0)) > 0):
			foods_seen[str(key)] = true


## Is this day key a food (trades.json goods: need "food")?
static func is_food(key: String) -> bool:
	Trades.ready()
	return Trades.cfg.goods.has(key) and Trades.cfg.goods[key] is Dictionary and str(Trades.cfg.goods[key].get("need", "")) == "food"


## Live goods L1b: an old save has no list of the foods seen: work it out from every day kept and the stock.
static func seen_from_past(stocks: Array) -> void:
	for tid in days:
		for e in days[tid]:
			note_seen(e)
	for st in stocks:
		for g in st:
			if is_food(str(g)) and int(st[g]) > 0:
				foods_seen[str(g)] = true


## A town is gone: forget it.
static func drop(tid: int) -> void:
	days.erase(tid)
	_open.erase(tid)
	_last.erase(tid)


## Every key these towns have an entry for, stored goods first, then by name.
static func keys(tids: Array) -> Array:
	var seen := {}
	for tid in tids:
		for e in days.get(tid, []):
			for k in e.goods:
				seen[k] = true
	var out := seen.keys()
	out.sort_custom(func(a, b):
		if is_stored(a) != is_stored(b):
			return is_stored(a)
		return str(a) < str(b))
	return out


## One number per day for the last `span` days (fewer if the towns are younger), oldest first,
## added up over `tids`: `field` is "made", "used", "in", "out", "lost" or "stock".
## Returns {"first": the first day's number, "values": [...]}.
## `field` is a side ("made", "used", "in", "out", "lost", "stock") or a reason ("kept_in").
static func series(tids: Array, key: String, field: String, span: int) -> Dictionary:
	var by_day := {}
	var newest := 0
	for tid in tids:
		for e in days.get(tid, []):
			newest = maxi(newest, int(e.day))
	var oldest := newest
	for tid in tids:
		if not (days.get(tid, []) as Array).is_empty():
			oldest = mini(oldest, int(days[tid][0].day))
	var first := maxi(maxi(1, oldest), newest - span + 1)     # not before the oldest of these towns' first days
	for tid in tids:
		for e in days.get(tid, []):
			if int(e.day) < first:
				continue
			if key == "food":                                  # RC5: every food added together
				by_day[int(e.day)] = float(by_day.get(int(e.day), 0.0)) + _food_sum(e, field)
				continue
			if not e.goods.has(key):
				continue
			var v := float(e.goods[key][field]) if e.goods[key].has(field) else float((e.goods[key].get("by", {}) as Dictionary).get(field, 0))   # a side, or one reason (issue 19)
			by_day[int(e.day)] = float(by_day.get(int(e.day), 0.0)) + v
	var values := []
	if newest > 0:
		for d in range(first, newest + 1):
			values.append(float(by_day.get(d, 0.0)))
	return {"first": first, "values": values}


## RC5: one side of a day's entry over every food. What was made, eaten and bought is added up (pieces of a kept food
## as the families they feed); the families that want food, and those that got some, are counted once, not once a food.
static func _food_sum(e: Dictionary, field: String) -> float:
	var sum := 0.0
	for g in e.goods:
		if not is_food(str(g)):
			continue
		var E: Dictionary = e.goods[g]
		var v := float(E[field]) if E.has(field) else float((E.get("by", {}) as Dictionary).get(field, 0))
		if field in ["wanted", "got"]:
			sum = maxf(sum, v)
		else:
			var G: Dictionary = Trades.cfg.goods[g]
			sum += v * (float(G.get("serves", 1)) if field == "bought" and bool(G.get("kept", false)) else 1.0)
	return sum


## RC5: is this record's key the good asked about ("food" = any food)?
static func _same(key: String, want: String) -> bool:
	return key == want or (want == "food" and is_food(key))


## The latest entry's breakdown for a key over these towns: {reason: n}.
static func latest_by(tids: Array, key: String) -> Dictionary:
	var out := {}
	for tid in tids:
		var list: Array = days.get(tid, [])
		if list.is_empty():
			continue
		for g in list[-1].goods:
			if not _same(str(g), key):
				continue
			for r in list[-1].goods[g].by:
				out[r] = int(out.get(r, 0)) + int(list[-1].goods[g].by[r])
	return out


## The idle makers of the latest day over these towns (each entry also gets "town").
static func latest_idle(tids: Array) -> Array:
	var out := []
	for tid in tids:
		var list: Array = days.get(tid, [])
		if list.is_empty():
			continue
		for w in list[-1].get("idle", []):
			var c: Dictionary = (w as Dictionary).duplicate()
			c["town"] = tid
			out.append(c)
	return out


## P3: who made (side "makers") or used ("users") this good on the latest day in these towns,
## grouped by job: [{"words", "n" (families), "amount", "places": [Vector2], "town"}].
static func latest_who(tids: Array, key: String, side: String) -> Array:
	var groups := {}
	var order := []
	for tid in tids:
		var list: Array = days.get(tid, [])
		if list.is_empty():
			continue
		for m in list[-1].get(side, []):
			if not _same(str(m.key), key):
				continue
			var gk := "%d|%s" % [int(tid), str(m.job)]
			if not groups.has(gk):
				groups[gk] = {"job": str(m.job), "n": 0, "amount": 0, "places": [], "town": tid, "houses": 0}
				order.append(gk)
			var g: Dictionary = groups[gk]
			g.n = int(g.n) + int(m.n)
			g.amount = int(g.amount) + int(m.get("made", m.get("used", 0)))
			g.houses = int(g.houses) + 1
			if m.has("at"):
				g.places.append(m.at)
	var out := []
	for gk in order:
		var g: Dictionary = groups[gk]
		var who := str(g.job) if g.has("name") else "%d %s famil%s" % [int(g.n), str(g.job), "y" if int(g.n) == 1 else "ies"]
		if int(g.houses) > 1 and int(g.n) > 0:
			who += " in %d houses" % int(g.houses)
		if int(g.n) <= 0:
			who = str(g.job)
		g["words"] = "%s: %d" % [who, int(g.amount)]
		out.append(g)
	return out


## P3: the latest day's idle or held-back makers that bear on this good in these towns: those of
## the good itself, and those waiting for it as their input.
static func latest_idle_for(tids: Array, key: String) -> Array:
	var out := []
	for w in latest_idle(tids):
		if _same(str(w.get("key", w.get("good", ""))), key) or str(w.get("input", "")) == key:
			out.append(w)
	return out


## v1.170: the day since which this idle reason (the same reason for the same good) has been on a town's
## list without a break, as far back as the lists are kept. `w` = one entry of latest_idle (with "town").
static func idle_since(w: Dictionary) -> int:
	var list: Array = days.get(int(w.get("town", 0)), [])
	var since := 0
	for k in range(list.size() - 1, -1, -1):
		var found := false
		for o in list[k].get("idle", []):
			if str(o.get("reason", "")) == str(w.get("reason", "")) and str(o.get("key", o.get("good", ""))) == str(w.get("key", w.get("good", ""))):
				found = true
		if not found:
			break
		since = int(list[k].day)
	return since


## Does an entry add up? "" if it does, else what is wrong (for tests): for every good,
## start + made + in - used - out - lost = stock, and nothing is "other".
static func fault(entry: Dictionary) -> String:
	for key in entry.get("goods", {}):
		var e: Dictionary = entry.goods[key]
		if is_stored(key):
			if int(e.start) + int(e.made) + int(e.in) - int(e.used) - int(e.out) - int(e.lost) != int(e.stock):
				return "%s does not add up on day %d" % [key, int(entry.day)]
			if int(e.by.get("other_in", 0)) + int(e.by.get("other_out", 0)) != 0:
				return "%s: %d in and %d out with no reason on day %d" % [key, int(e.by.get("other_in", 0)), int(e.by.get("other_out", 0)), int(entry.day)]
		elif int(e.made) + int(e.in) != int(e.used) + int(e.out) + int(e.lost):
			return "%s: made and brought %d, used, sent and lost %d on day %d" % [key, int(e.made) + int(e.in), int(e.used) + int(e.out) + int(e.lost), int(entry.day)]
	return ""


## One idle maker in plain words: "2 fishing families idle: no boat".
static func idle_words(w: Dictionary) -> String:
	ready()
	if str(w.get("words", "")) != "":
		return str(w.words)
	return "%s: %s" % [str(w.get("who", "a maker")), str(cfg.idle.get(str(w.reason), str(w.reason)))]
