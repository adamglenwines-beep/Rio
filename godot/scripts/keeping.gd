class_name Keeping
extends RefCounted
## Issue 19 (v1.144): goods keep for different times. Rules only; numbers in data/trades.json
## (goods.<good>.keeps_days, keeping.*).
##
## A day good (fish, lemons, firewood...) used to be lost at the end of every day if nobody had it.
## Now each good keeps for `keeps_days` days: 1 = only the day it is made (as before), 7 = a week,
## -1 = never spoils. What is left at the end of a day goes back on its stall the next morning
## (the oldest is sold first) until it spoils. Goods kept in the town's stock (stone, timber,
## salted fish, cloth) are not touched here: they never spoiled.
##
## A town's book carries "carry": {good: [[units, days old], ...]} (oldest first) and, after each
## day, "carry_note": {good: {"in": units put out from earlier days, "kept": carried to tomorrow,
## "spoiled": units thrown away}} for the records.

static func keeps(good: String) -> int:
	if StockLive.has(good):                                    # O11 step 4: stone, timber and all else in the stock
		return -1
	Trades.ready()
	if not Trades.cfg.goods.has(good):                         # a records key named after the need (wood's is "fuel")
		for g in Trades.cfg.goods:
			if g != "about" and Trades.cfg.goods[g] is Dictionary and str(Trades.cfg.goods[g].get("need", "")) == good:
				good = g
				break
	NewTime.ready()
	if NewTime.all_live() and (NewTime.cfg.get("keeps", {}) as Dictionary).has(good):   # T4: a sunrise is a week
		return int(NewTime.cfg.keeps[good])
	return int((Trades.cfg.goods.get(good, {}) as Dictionary).get("keeps_days", 1))


## Units of each good carried over from earlier days: {good: n}. These go on the stall with the day's own.
static func carried(book: Dictionary) -> Dictionary:
	var out := {}
	for g in book.get("carry", {}):
		var n := 0
		for b in book.carry[g]:
			n += int(b[0])
		if n > 0:
			out[g] = n
	return out


## The end of a town's day. `goods` = the day's work per good (Trades.work: caught, brought, left,
## no_stall, in_store), `shipped` = {good: units the boats and the trade post took of what was left}.
## Keeps the newest of what is left, ages it a day, throws away what has spoiled. Returns the note.
static func day(book: Dictionary, goods: Dictionary, shipped: Dictionary) -> Dictionary:
	Trades.ready()
	var most := int(Trades.cfg.get("keeping", {}).get("most_units", 200))
	var carry: Dictionary = book.get("carry", {})
	var note := {}
	var next := {}
	for good in goods:
		if bool(Trades.cfg.goods.get(good, {}).get("kept", false)):
			continue
		var G: Dictionary = goods[good]
		var old: Array = carry.get(good, [])
		var had := 0
		for b in old:
			had += int(b[0])
		var rest := int(G.get("left", 0)) + int(G.get("no_stall", 0)) + int(G.get("in_store", 0))
		rest -= mini(rest, int(shipped.get(good, 0)))
		var k := keeps(good)
		# what is left is the newest: today's own first, then the younger of the carried batches
		var fresh := maxi(0, int(G.get("caught", 0)) + int(G.get("brought", 0)) + int(G.get("brought_store", 0)))
		var left := mini(rest, (int(Trades.cfg.keeping.rest.most_units) if rests(good) else most) if k != 1 else rest)
		var batches := []
		var take := mini(left, fresh)
		if take > 0:
			batches.append([take, 0])
		left -= take
		for i in range(old.size() - 1, -1, -1):
			if left <= 0:
				break
			var t := mini(left, int(old[i][0]))
			batches.push_front([t, int(old[i][1])])
			left -= t
		var kept := []
		var spoiled := rest
		for b in batches:
			var age := int(b[1]) + 1
			if k < 0 or age < k:
				kept.append([int(b[0]), age])
				spoiled -= int(b[0])
		var n_kept := 0
		for b in kept:
			n_kept += int(b[0])
		if not kept.is_empty():
			next[good] = kept
		if had > 0 or n_kept > 0 or spoiled > 0:
			note[good] = {"in": had, "kept": n_kept, "spoiled": spoiled}
	book["carry"] = next
	book["carry_note"] = note
	return note


## O8, O9 (28 Dec 2026): the foods that keep and are carried live: what the town holds of them is what lies there crate by crate (LiveFish.there), not the day's sum.
## Called after day().
static func live(book: Dictionary, there: Dictionary) -> void:
	for g in NewTime.goods():
		if keeps(str(g)) >= 0:
			continue
		var s := GoodsLive.sum_name(str(g))                       # (O11: firewood is "wood" here)
		(book.carry as Dictionary).erase(s)
		if StockLive.has(str(g)):                                 # O11 step 4: it is in the stock, or on its stall (Trades: town.on_stalls)
			continue
		if int(there.get(g, 0)) > 0:
			book.carry[s] = [[int(there[g]), 1]]


## O8, O9: do the makers of this good rest when the town holds enough?
static func rests(good: String) -> bool:
	Trades.ready()
	if good == "wood" and not GoodsLive.has("fuel"):         # (firewood on the daily sum: as before O11)
		return false
	return (Trades.cfg.keeping.rest.goods as Array).has(good)


## O8, O9: the most of a good that a town got rid of (bought and sent away) in one of its last days.
static func used(book: Dictionary, good: String) -> int:
	var days: Array = Records.days.get(int(book.get("id", 0)), [])
	var most := 0
	var over := Furniture.lasts(good)                          # O16: what is fetched every so many days, many on one day: the middle of so many days
	if over > 0:
		for e in days.slice(-over):
			var b2: Dictionary = (e.goods.get(good, {}) as Dictionary).get("by", {})
			most += int(b2.get("bought", 0)) + int(b2.get("route_out", 0))
		return ceili(float(most) / float(over))
	for e in days.slice(-int(Trades.cfg.keeping.rest.use_days)):
		var by: Dictionary = (e.goods.get(GoodsLive.key_of(good), {}) as Dictionary).get("by", {})
		most = maxi(most, int(by.get("bought", 0)) + int(by.get("route_out", 0)))
	return most


## O8, O9: what is enough of this good for the town: the player's limit, or some days of what it uses.
static func enough(book: Dictionary, good: String) -> int:
	var l := Limits.limit(book, good) if good != "wood" else -1   # (O11: the player's limit on wood is for timber; here it is firewood)
	var R: Dictionary = Trades.cfg.keeping.rest
	return l if l >= 0 else maxi(int(R.get("least_of", {}).get(good, R.least)), int(R.days) * used(book, good))


## O8, O9: for a town's day (Trades.work, town.rest): {good: [what it holds, what is enough, how much is wanted from its makers today, how much it uses in a day]}. {} = nobody rests.
static func resting(book: Dictionary) -> Dictionary:
	Trades.ready()
	var R: Dictionary = Trades.cfg.keeping.rest
	var out := {}
	if not bool(R.on) or not Records.on or (Records.days.get(int(book.get("id", 0)), []) as Array).is_empty():
		return out
	var holds := carried(book)
	for g in R.goods:
		if not rests(str(g)):
			continue
		var most := enough(book, str(g))
		var have := int(holds.get(g, 0))
		var uses := used(book, str(g))
		if Furniture.lasts(str(g)) > 0:                            # O16: little timber: only what families are due, none to keep or to sell
			var low := Furniture.low(book, str(g))
			var due := Furniture.orders(int(book.get("id", 0)), str(g))
			if low >= 0 and due >= 0 and have < most:
				out[g] = [have, most, maxi(0, due - have), uses, low]
				continue
		if uses == 0 and have < most:                              # (nobody has bought any yet: a new good fills its stalls first)
			continue
		out[g] = [have, most, 0 if most <= 0 or have >= most and Furniture.lasts(str(g)) > 0 else maxi(0, roundi(uses + (most - have) * float(R.catch_up))), uses]
	return out


## Words for a panel: "keeps 7 days", "keeps one day", "never spoils".
static func words(good: String) -> String:
	var k := keeps(good)
	return "never spoils" if k < 0 else ("keeps only the day it is made" if k == 1 else "keeps %d days" % k)
