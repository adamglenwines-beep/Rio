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
	Trades.ready()
	if not Trades.cfg.goods.has(good):                         # a records key named after the need (wood's is "fuel")
		for g in Trades.cfg.goods:
			if g != "about" and Trades.cfg.goods[g] is Dictionary and str(Trades.cfg.goods[g].get("need", "")) == good:
				good = g
				break
	if not bool(Trades.cfg.get("keeping", {}).get("on", true)):
		return 1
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
		var left := mini(rest, most if k != 1 else rest)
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


## Words for a panel: "keeps 7 days", "keeps one day", "never spoils".
static func words(good: String) -> String:
	var k := keeps(good)
	return "never spoils" if k < 0 else ("keeps only the day it is made" if k == 1 else "keeps %d days" % k)
